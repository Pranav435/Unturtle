import CoreAudio
import Foundation

/// Reports whether some app is using an audio input (a call). It listens to
/// `kAudioDevicePropertyDeviceIsRunningSomewhere` on every input-capable device and to the device
/// list. It never opens the microphone, so it needs no entitlement.
/// `onChange(true)` fires after 10 s of continuous input use; `onChange(false)` as soon as none is in use.
@MainActor
final class CallMonitor {
    private let onChange: @MainActor (Bool) -> Void
    private var listeners: [AudioObjectID: AudioObjectPropertyListenerBlock] = [:]
    private var deviceListListener: AudioObjectPropertyListenerBlock?
    private var pending: DispatchWorkItem?
    private var reported = false
    private var stopped = false

    private static let holdSeconds = 10.0
    private nonisolated(unsafe) static var devicesAddress = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    private nonisolated(unsafe) static var runningAddress = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)

    init(onChange: @escaping @MainActor (Bool) -> Void) {
        self.onChange = onChange
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            MainActor.assumeIsolated { self?.rescan() }
        }
        deviceListListener = block
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &Self.devicesAddress, .main, block)
        rescan()
    }

    func stop() {
        guard !stopped else { return }
        stopped = true
        pending?.cancel(); pending = nil
        for (id, block) in listeners { AudioObjectRemovePropertyListenerBlock(id, &Self.runningAddress, .main, block) }
        listeners.removeAll()
        if let block = deviceListListener {
            AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &Self.devicesAddress, .main, block)
        }
        deviceListListener = nil
        if reported { reported = false; onChange(false) }
    }

    /// Re-reads the device list, adjusts the per-device listeners, then re-evaluates.
    private func rescan() {
        guard !stopped else { return }
        let inputs = Set(Self.inputDevices())
        for id in listeners.keys where !inputs.contains(id) {
            if let block = listeners.removeValue(forKey: id) {
                AudioObjectRemovePropertyListenerBlock(id, &Self.runningAddress, .main, block)
            }
        }
        for id in inputs where listeners[id] == nil {
            let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                MainActor.assumeIsolated { self?.evaluate() }
            }
            listeners[id] = block
            AudioObjectAddPropertyListenerBlock(id, &Self.runningAddress, .main, block)
        }
        evaluate()
    }

    private func evaluate() {
        guard !stopped else { return }
        let inUse = listeners.keys.contains(where: Self.isRunning)
        if inUse {
            guard !reported, pending == nil else { return }
            let work = DispatchWorkItem { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, !self.stopped else { return }
                    self.pending = nil
                    if self.listeners.keys.contains(where: Self.isRunning), !self.reported {
                        self.reported = true
                        self.onChange(true)
                    }
                }
            }
            pending = work
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.holdSeconds, execute: work)
        } else {
            pending?.cancel(); pending = nil
            if reported { reported = false; onChange(false) }
        }
    }

    private nonisolated static func isRunning(_ id: AudioObjectID) -> Bool {
        var address = runningAddress
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value)
        return status == noErr && value != 0
    }

    private nonisolated static func inputDevices() -> [AudioObjectID] {
        var address = devicesAddress
        var size: UInt32 = 0
        let system = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr else { return [] }
        return ids.filter(hasInput)
    }

    private nonisolated static func hasInput(_ id: AudioObjectID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration, mScope: kAudioObjectPropertyScopeInput, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr, size > 0 else { return false }
        let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { raw.deallocate() }
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, raw) == noErr else { return false }
        let list = UnsafeMutableAudioBufferListPointer(raw.assumingMemoryBound(to: AudioBufferList.self))
        return list.contains { $0.mNumberChannels > 0 }
    }
}
