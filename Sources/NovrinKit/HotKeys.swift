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

    /// Whether macOS itself uses these keys, as switched on in Keyboard settings.
    public static func isMacShortcut(_ combo: KeyCombo) -> Bool {
        var list: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&list) == noErr, let all = list?.takeRetainedValue() as? [[String: Any]] else { return false }
        // Arrows, F-keys, Home, End, Page and ⌦ carry the Fn mark by themselves; elsewhere it means Fn is held, which is another shortcut
        let fn = 1 << 17, marked = [96, 97, 98, 99, 100, 101, 103, 109, 111, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 124, 125, 126].contains(Int(combo.keyCode))
        return all.contains {
            guard $0[kHISymbolicHotKeyEnabled as String] as? Bool == true, $0[kHISymbolicHotKeyCode as String] as? Int == Int(combo.keyCode),
                  let keys = $0[kHISymbolicHotKeyModifiers as String] as? Int, marked || keys & fn == 0 else { return false }
            return keys & (cmdKey | optionKey | controlKey | shiftKey) == Int(combo.carbonModifiers)
        }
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
