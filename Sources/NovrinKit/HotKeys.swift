import AppKit
import Carbon.HIToolbox

/// System-wide shortcuts. They need no special permission.
@MainActor public final class HotKeys {
    public static let shared = HotKeys()
    /// True while a shortcut is being recorded, so pressing the current one does not fire it.
    public var suspended = false

    private struct Entry { let ref: EventHotKeyRef; let action: () -> Void }
    private var entries: [UInt32: Entry] = [:]
    private var names: [String: UInt32] = [:]
    private var nextID: UInt32 = 1
    private var handler: EventHandlerRef?

    /// Registers or replaces the shortcut called `name`. Returns false when macOS refuses it, usually because
    /// another app has it; the previous shortcut then stays in place.
    @discardableResult
    public func set(_ combo: KeyCombo, for name: String, action: @escaping () -> Void) -> Bool {
        installHandler()
        let id = nextID
        nextID += 1
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(UInt32(combo.keyCode), combo.carbonModifiers, EventHotKeyID(signature: 0x4E56_524E, id: id),
                                         GetEventDispatcherTarget(), OptionBits(kEventHotKeyExclusive), &ref)
        guard status == noErr, let ref else { return false }
        remove(name)
        entries[id] = Entry(ref: ref, action: action)
        names[name] = id
        return true
    }

    public func remove(_ name: String) {
        guard let id = names.removeValue(forKey: name), let entry = entries.removeValue(forKey: id) else { return }
        UnregisterEventHotKey(entry.ref)
    }

    fileprivate func fire(_ id: UInt32) {
        guard !suspended else { return }
        entries[id]?.action()
    }

    private func installHandler() {
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { _, event, _ in
            var hotKey = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                                           MemoryLayout<EventHotKeyID>.size, nil, &hotKey)
            guard status == noErr else { return status }
            let id = hotKey.id
            MainActor.assumeIsolated { HotKeys.shared.fire(id) }
            return noErr
        }, 1, &spec, nil, &handler)
    }
}
