import Carbon.HIToolbox

/// ⌃⇧U acts on the current prompt (DECISIONS #12). Carbon hot keys need no permission.
/// Not ⌃⌥: that is the VoiceOver modifier, and VoiceOver users must keep it.
final class GlobalHotkey {
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    fileprivate let action: @MainActor () -> Void

    init(action: @escaping @MainActor () -> Void) {
        self.action = action
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let me = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, _, user in
            guard let user else { return noErr }
            MainActor.assumeIsolated {
                Unmanaged<GlobalHotkey>.fromOpaque(user).takeUnretainedValue().action()
            }
            return noErr
        }, 1, &spec, me, &handler)
        let id = EventHotKeyID(signature: OSType(0x554E_5452), id: 1) // 'UNTR'
        RegisterEventHotKey(UInt32(kVK_ANSI_U), UInt32(controlKey | shiftKey), id, GetApplicationEventTarget(), 0, &hotKey)
    }
}
