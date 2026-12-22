import AppKit

/// A small window opened by a shortcut. It takes the keyboard without making its app the active one.
public final class KeyPanel: NSPanel {
    /// Sees every key first. Returns true when it used it.
    public var onKey: ((NSEvent) -> Bool)?
    override public var canBecomeKey: Bool { true }

    public convenience init(title: String, size: NSSize) {
        self.init(contentRect: NSRect(origin: .zero, size: size), styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: true)
        self.title = title
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        appearance = NSAppearance(named: .darkAqua)
    }

    /// `raised` is how far above the middle, as a part of the screen's height.
    public func showOnScreenWithMouse(raised: Double) {
        let mouse = NSEvent.mouseLocation
        let area = (NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main)?.visibleFrame ?? .zero
        setFrameOrigin(NSPoint(x: area.midX - frame.width / 2, y: area.midY - frame.height / 2 + area.height * raised))
        makeKeyAndOrderFront(nil)
    }

    /// While an input method is composing (Chinese, Japanese, accents), the keys belong to it.
    private var composing: Bool { (firstResponder as? NSTextView)?.hasMarkedText() ?? false }

    override public func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, !composing, onKey?(event) == true { return }
        super.sendEvent(event)
    }

    /// ⌘ keys arrive here first. A borderless panel has no menu to give text fields ⌘A, ⌘C, ⌘V and ⌘X.
    override public func performKeyEquivalent(with event: NSEvent) -> Bool {
        if composing { return super.performKeyEquivalent(with: event) }
        if onKey?(event) == true { return true }
        let actions: [String: Selector] = ["a": #selector(NSText.selectAll(_:)), "c": #selector(NSText.copy(_:)), "v": #selector(NSText.paste(_:)), "x": #selector(NSText.cut(_:))]
        if event.plainModifiers == .command, let action = actions[event.commandKey], firstResponder?.tryToPerform(action, with: nil) == true { return true }
        return super.performKeyEquivalent(with: event)
    }
}

public extension NSEvent {
    /// Only ⌘, ⌥, ⌃ and ⇧: arrow keys carry other flags too.
    var plainModifiers: ModifierFlags { modifierFlags.intersection([.command, .option, .control, .shift]) }
    /// The letter with ⌘ held, which is a Latin one on Russian, Greek and similar keyboards too.
    var commandKey: String { (characters ?? "").lowercased() }
    /// 1 to 9 by the key's place, since French keyboards need ⇧ for digits, or by the character on a number pad.
    var digit: Int? {
        if let i = [18, 19, 20, 21, 23, 22, 26, 28, 25].firstIndex(of: Int(keyCode)) { return i + 1 }
        return Int(commandKey).flatMap { (1...9).contains($0) ? $0 : nil }
    }
}
