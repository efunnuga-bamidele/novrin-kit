import AppKit
import NovrinUI
import SwiftUI

let emblem = Emblem(light: 0xA5BDFF, middle: 0x3554D1, dark: 0x16206B, body: Emblem.circle, marks: [
    .init("M120 78l12 30 30 12-30 12-12 30-12-30-30-12 30-12Z"),
])

struct RootView: View {
    @State private var section = "home"
    private let sections = [
        AppSection("home", "Home", emblem: emblem, palette: .indigo),
        AppSection("settings", "Settings", emblem: .settings, palette: .violet, atBottom: true),
    ]

    var body: some View {
        Shell(sections, current: $section) { id in
            switch id {
            case "settings": PageHead("Settings", note: "Nothing to set yet.").frame(maxHeight: .infinity)
            default: IntroPage(emblem, title: "__TITLE__", tagline: "Say what the app does in one line.", features: ["First feature", "Second feature"])
            }
        }
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private lazy var window = AppWindow.make(title: "__NAME__", content: RootView())

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make(app: "__NAME__")
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

IconExport.runIfAsked(emblem: emblem, palette: .indigo)
let delegate = AppDelegate()
NSApplication.shared.delegate = delegate
NSApp.setActivationPolicy(.regular)
NSApp.run()
