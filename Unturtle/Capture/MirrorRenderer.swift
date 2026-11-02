import CoreImage
import CoreVideo
import Foundation
import Metal
import Vision

/// Break room mirror: the person sharp, the room behind them blurred and dimmed, flipped
/// horizontally like a mirror. Runs on the capture queue only (one instance, one thread).
/// Output goes into a small pool of IOSurface-backed BGRA buffers; the caller keeps just the
/// latest one (the single mirror slot) and nothing here touches disk.
nonisolated final class MirrorRenderer: @unchecked Sendable {
    /// Blur radius (px) and brightness of the room behind the person.
    static let roomBlur = 24.0
    static let roomDim = 0.45

    private let context: CIContext
    private let request: VNGeneratePersonSegmentationRequest
    private let handler = VNSequenceRequestHandler()
    private var pool: CVPixelBufferPool?
    private let poolLock = NSLock()
    private var poolWidth = 0
    private var poolHeight = 0
    private let colorSpace = CGColorSpaceCreateDeviceRGB()

    /// Rolling cost of segmentation + composite in ms.
    private(set) var msRolling: Double = 0

    init() {
        if let device = MTLCreateSystemDefaultDevice() {
            context = CIContext(mtlDevice: device, options: [.cacheIntermediates: false])
        } else {
            context = CIContext(options: [.cacheIntermediates: false])
        }
        request = VNGeneratePersonSegmentationRequest()
        request.qualityLevel = .balanced
        request.outputPixelFormat = kCVPixelFormatType_OneComponent8
    }

    /// Renders one mirror frame, or nil if no output buffer could be made.
    func render(_ input: CVPixelBuffer) -> CVPixelBuffer? {
        let t0 = CFAbsoluteTimeGetCurrent()
        let width = CVPixelBufferGetWidth(input), height = CVPixelBufferGetHeight(input)
        guard let out = makeBuffer(width: width, height: height) else { return nil }

        let extent = CGRect(x: 0, y: 0, width: width, height: height)
        let source = CIImage(cvPixelBuffer: input)
        var composite = Self.dim(source, by: Self.roomDim)  // fallback: a uniformly dimmed mirror

        if let mask = segment(input) {
            let maskImage = CIImage(cvPixelBuffer: mask)
            let scaled = maskImage.transformed(by: CGAffineTransform(
                scaleX: extent.width / maskImage.extent.width, y: extent.height / maskImage.extent.height))
            // A Gaussian sigma of radius / 2 gives a visible spread of about the radius.
            let blurred = Self.dim(source.clampedToExtent().applyingGaussianBlur(sigma: Self.roomBlur / 2).cropped(to: extent), by: Self.roomDim)
            let blend = CIFilter(name: "CIBlendWithMask")
            blend?.setValue(source, forKey: kCIInputImageKey)
            blend?.setValue(blurred, forKey: kCIInputBackgroundImageKey)
            blend?.setValue(scaled, forKey: kCIInputMaskImageKey)
            if let result = blend?.outputImage { composite = result }
        }

        let flipped = composite.transformed(by: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: extent.width, ty: 0))
        context.render(flipped, to: out, bounds: extent, colorSpace: colorSpace)

        let ms = (CFAbsoluteTimeGetCurrent() - t0) * 1000
        msRolling = msRolling == 0 ? ms : msRolling * 0.95 + ms * 0.05
        return out
    }

    private func segment(_ buffer: CVPixelBuffer) -> CVPixelBuffer? {
        do { try handler.perform([request], on: buffer) } catch { return nil }
        return (request.results?.first as? VNPixelBufferObservation)?.pixelBuffer
    }

    private static func dim(_ image: CIImage, by factor: Double) -> CIImage {
        let f = CIFilter(name: "CIColorMatrix")
        f?.setValue(image, forKey: kCIInputImageKey)
        f?.setValue(CIVector(x: factor, y: 0, z: 0, w: 0), forKey: "inputRVector")
        f?.setValue(CIVector(x: 0, y: factor, z: 0, w: 0), forKey: "inputGVector")
        f?.setValue(CIVector(x: 0, y: 0, z: factor, w: 0), forKey: "inputBVector")
        return f?.outputImage ?? image
    }

    /// Drops the buffer pool so no rendered frame stays in memory once the room closes or the
    /// pipeline stops. Safe from any thread; the next render makes a fresh pool.
    func releasePool() {
        poolLock.withLock {
            if let pool { CVPixelBufferPoolFlush(pool, .excessBuffers) }
            pool = nil
            poolWidth = 0
            poolHeight = 0
        }
    }

    private func makeBuffer(width: Int, height: Int) -> CVPixelBuffer? {
        poolLock.lock()
        defer { poolLock.unlock() }
        if pool == nil || poolWidth != width || poolHeight != height {
            let attributes: [CFString: Any] = [
                kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey: width,
                kCVPixelBufferHeightKey: height,
                kCVPixelBufferIOSurfacePropertiesKey: [String: Any](),
                kCVPixelBufferMetalCompatibilityKey: true,
            ]
            var newPool: CVPixelBufferPool?
            CVPixelBufferPoolCreate(nil, [kCVPixelBufferPoolMinimumBufferCountKey: 3] as CFDictionary, attributes as CFDictionary, &newPool)
            pool = newPool
            poolWidth = width
            poolHeight = height
        }
        guard let pool else { return nil }
        var buffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
        return buffer
    }
}
