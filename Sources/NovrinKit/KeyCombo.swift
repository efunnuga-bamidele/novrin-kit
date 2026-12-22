import AppKit
import Carbon.HIToolbox

/// A keyboard shortcut: a physical key plus modifiers.
public struct KeyCombo: Codable, Equatable, Sendable {
    public var keyCode: UInt16
    public var command, option, control, shift: Bool

    public init(keyCode: UInt16, command: Bool = false, option: Bool = false, control: Bool = false, shift: Bool = false) {
        self.keyCode = keyCode
        self.command = command
        self.option = option
        self.control = control
        self.shift = shift
    }

    @MainActor public init(event: NSEvent) {
        let m = event.modifierFlags
        self.init(keyCode: event.keyCode, command: m.contains(.command), option: m.contains(.option),
                  control: m.contains(.control), shift: m.contains(.shift))
    }

    /// A system-wide shortcut without ⌘, ⌥ or ⌃ would take a normal key away from every app.
    public var isUsable: Bool { command || option || control }

    var carbonModifiers: UInt32 {
        UInt32((command ? cmdKey : 0) | (option ? optionKey : 0) | (control ? controlKey : 0) | (shift ? shiftKey : 0))
    }

    @MainActor public var label: String {
        (control ? "⌃" : "") + (option ? "⌥" : "") + (shift ? "⇧" : "") + (command ? "⌘" : "") + KeyLayout.name(of: keyCode)
    }
}

/// What the keys mean on the keyboard layout in use.
@MainActor public enum KeyLayout {
    private static let special: [Int: String] = [
        kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦", kVK_Escape: "⎋",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
        kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
    ]

    public static func name(of keyCode: UInt16) -> String {
        special[Int(keyCode)] ?? character(for: keyCode)?.uppercased() ?? "Key \(keyCode)"
    }

    /// The key that types `character` with ⌘ held: ⌘V is not on the same key on every layout.
    public static func keyCode(typing character: String) -> UInt16? {
        (0..<UInt16(128)).first { self.character(for: $0, command: true) == character }
    }

    static func character(for keyCode: UInt16, command: Bool = false) -> String? {
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let raw = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue() as Data
        var dead: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let status = data.withUnsafeBytes { bytes in
            UCKeyTranslate(bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress, keyCode, UInt16(kUCKeyActionDown),
                           command ? UInt32(cmdKey >> 8) : 0, UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask),
                           &dead, characters.count, &length, &characters)
        }
        guard status == noErr, length > 0 else { return nil }
        let text = String(utf16CodeUnits: characters, count: length)
        return text.unicodeScalars.allSatisfy { $0.value > 32 && $0.value != 127 } ? text : nil
    }
}
