import NovrinKit
import SwiftUI

/// Shows a shortcut, or “None”; click it and press new keys to change it. ⎋ cancels.
public struct ShortcutField: View {
    let combo: KeyCombo?
    /// Returns a message when the shortcut cannot be used.
    let change: (KeyCombo) -> String?
    @State private var recording = false
    @State private var problem: String?
    @State private var monitor: Any?

    public init(_ combo: KeyCombo?, change: @escaping (KeyCombo) -> String?) {
        self.combo = combo
        self.change = change
    }

    public var body: some View {
        HStack(spacing: 10) {
            if let problem { Text(problem).font(.system(size: 12)).foregroundStyle(Tone.failure) }
            Button(recording ? "Press the keys…" : combo?.label ?? "None") { recording ? stop() : start() }
                .buttonStyle(.chip)
                .accessibilityLabel(recording ? "Press the new shortcut" : combo.map { "Shortcut \($0.label). Change" } ?? "No shortcut. Set one")
        }
        .onDisappear(perform: stop)
        // Left half done, it would go on taking every key and keep the shortcut switched off
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in if recording { stop() } }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in if recording { stop() } }
    }

    private func start() {
        problem = nil
        recording = true
        HotKeys.shared.suspended = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let pressed = KeyCombo(event: event)
            let escape = event.keyCode == 53 && !pressed.isUsable
            if !escape {
                problem = pressed.isUsable ? change(pressed) : "Include ⌘, ⌥ or ⌃"
                if problem != nil, !pressed.isUsable { return nil }
            }
            stop()
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recording = false
        HotKeys.shared.suspended = false
    }
}
