import CoreAudio
import Foundation

/// Reports whether some app is using an audio input (a call). On macOS 14.2+ it reads, per audio
/// process object (`kAudioHardwarePropertyProcessObjectList`), `kAudioProcessPropertyIsRunningInput`,
/// skipping our own PID, so playback through a duplex headset isn't mistaken for a call. Below 14.2
/// it falls back to `kAudioDevicePropertyDeviceIsRunningSomewhere` on every input-capable device
/// (device-wide, so less precise). It never opens the microphone, so it needs no entitlement.
/// `onChange(true)` fires after 10 s of continuous input use; `onChange(false)` as soon as none is in use.
@MainActor
final class CallMonitor {
    private let onChange: @MainActor (Bool) -> Void
    private var listeners: [AudioObjectID: AudioObjectPropertyListenerBlock] = [:]
    /// 14.2+: per-process IsRunningInput listeners, and the process-list listener.
    private var processListeners: [AudioObjectID: AudioObjectPropertyListenerBlock] = [:]
    private var processListListener: AudioObjectPropertyListenerBlock?
    private var deviceListListener: AudioObjectPropertyListenerBlock?
    private var pending: DispatchWorkItem?
    private var reported = false
    private var stopped = false

    private static let holdSeconds = 10.0
    private nonisolated(unsafe) static var devicesAddress = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    private nonisolated(unsafe) static var runningAddress = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)

    @available(macOS 14.2, *)
    private nonisolated static var processListAddress: AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyProcessObjectList, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }
    @available(macOS 14.2, *)
    private nonisolated static var processInputAddress: AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyIsRunningInput, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }
    @available(macOS 14.2, *)
    private nonisolated static var processPIDAddress: AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyPID, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }

    init(onChange: @escaping @MainActor (Bool) -> Void) {
        self.onChange = onChange
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            MainActor.assumeIsolated { self?.rescan() }
        }
        if #available(macOS 14.2, *) {
            processListListener = block
            var address = Self.processListAddress
            AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, .main, block)
        } else {
            deviceListListener = block
            AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &Self.devicesAddress, .main, block)
        }
        rescan()
    }

    func stop() {
        guard !stopped else { return }
        stopped = true
        pending?.cancel(); pending = nil
        for (id, block) in listeners { AudioObjectRemovePropertyListenerBlock(id, &Self.runningAddress, .main, block) }
        listeners.removeAll()
        if #available(macOS 14.2, *) {
            var input = Self.processInputAddress
            for (id, block) in processListeners { AudioObjectRemovePropertyListenerBlock(id, &input, .main, block) }
            if let block = processListListener {
                var list = Self.processListAddress
                AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &list, .main, block)
            }
        }
        processListeners.removeAll()
        processListListener = nil
        if let block = deviceListListener {
            AudioObjectRemovePropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &Self.devicesAddress, .main, block)
        }
        deviceListListener = nil
        if reported { reported = false; onChange(false) }
    }

    /// Re-reads the device list, adjusts the per-device listeners, then re-evaluates.
    private func rescan() {
        guard !stopped else { return }
        if #available(macOS 14.2, *) { rescanProcesses(); return }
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

    /// 14.2+: re-reads the process list and adjusts the per-process IsRunningInput listeners.
    @available(macOS 14.2, *)
    private func rescanProcesses() {
        let procs = Set(Self.processObjects())
        var address = Self.processInputAddress
        for id in processListeners.keys where !procs.contains(id) {
            if let block = processListeners.removeValue(forKey: id) {
                AudioObjectRemovePropertyListenerBlock(id, &address, .main, block)
            }
        }
        for id in procs where processListeners[id] == nil {
            let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                MainActor.assumeIsolated { self?.evaluate() }
            }
            processListeners[id] = block
            AudioObjectAddPropertyListenerBlock(id, &address, .main, block)
        }
        evaluate()
    }

    private func anyInputInUse() -> Bool {
        if #available(macOS 14.2, *) {
            let me = ProcessInfo.processInfo.processIdentifier
            return processListeners.keys.contains { Self.processIsRunningInput($0) && Self.processPID($0) != me }
        }
        return listeners.keys.contains(where: Self.isRunning)
    }

    @available(macOS 14.2, *)
    private nonisolated static func processObjects() -> [AudioObjectID] {
        var address = processListAddress
        var size: UInt32 = 0
        let system = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr else { return [] }
        return ids
    }

    @available(macOS 14.2, *)
    private nonisolated static func processIsRunningInput(_ id: AudioObjectID) -> Bool {
        var address = processInputAddress
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr && value != 0
    }

    @available(macOS 14.2, *)
    private nonisolated static func processPID(_ id: AudioObjectID) -> pid_t {
        var address = processPIDAddress
        var value: pid_t = -1
        var size = UInt32(MemoryLayout<pid_t>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr else { return -1 }
        return value
    }

    private func evaluate() {
        guard !stopped else { return }
        let inUse = anyInputInUse()
        if inUse {
            guard !reported, pending == nil else { return }
            let work = DispatchWorkItem { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, !self.stopped else { return }
                    self.pending = nil
                    if self.anyInputInUse(), !self.reported {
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
