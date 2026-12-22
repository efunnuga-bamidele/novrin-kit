import AppKit
import SwiftUI

/// The standard Novrin window: 1200 × 740, the content under a clear title bar.
@MainActor public enum AppWindow {
    public static func make(title: String, minimum: NSSize = NSSize(width: 940, height: 620), content: some View) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1200, height: 740),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = title
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(Color(hex: 0x10063A))
        let host = NSHostingView(rootView: content)
        host.sizingOptions = []
        // As the window's own content view, SwiftUI would set the smallest size back to nothing
        let box = NSView(frame: NSRect(origin: .zero, size: window.contentLayoutRect.size))
        host.frame = box.bounds
        host.autoresizingMask = [.width, .height]
        box.addSubview(host)
        window.contentView = box
        window.contentMinSize = minimum
        window.center()
        window.setFrameAutosaveName(title)
        return window
    }
}

/// The menu bar. Without an Edit menu, ⌘C and ⌘V do nothing in text fields.
@MainActor public enum MainMenu {
    public static func make(app name: String, extra: [NSMenuItem] = []) -> NSMenu {
        let main = NSMenu()
        func add(_ title: String, _ items: [NSMenuItem]) -> NSMenu {
            let menu = NSMenu(title: title)
            items.forEach(menu.addItem)
            let holder = NSMenuItem()
            holder.submenu = menu
            main.addItem(holder)
            return menu
        }
        func item(_ title: String, _ action: Selector, _ key: String, _ flags: NSEvent.ModifierFlags = .command) -> NSMenuItem {
            let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
            i.keyEquivalentModifierMask = flags
            return i
        }
        _ = add(name, [
            item("About \(name)", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""), .separator(),
            item("Hide \(name)", #selector(NSApplication.hide(_:)), "h"),
            item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
            item("Show All", #selector(NSApplication.unhideAllApplications(_:)), ""), .separator(),
            item("Quit \(name)", #selector(NSApplication.terminate(_:)), "q"),
        ])
        extra.forEach(main.addItem)
        _ = add("Edit", [
            item("Undo", Selector(("undo:")), "z"), item("Redo", Selector(("redo:")), "z", [.command, .shift]), .separator(),
            item("Cut", #selector(NSText.cut(_:)), "x"), item("Copy", #selector(NSText.copy(_:)), "c"),
            item("Paste", #selector(NSText.paste(_:)), "v"), item("Select All", #selector(NSText.selectAll(_:)), "a"),
        ])
        NSApp.windowsMenu = add("Window", [
            item("Close", #selector(NSWindow.performClose(_:)), "w"), item("Minimise", #selector(NSWindow.performMiniaturize(_:)), "m"),
            item("Zoom", #selector(NSWindow.performZoom(_:)), ""),
        ])
        return main
    }
}

/// `App --export-icon icon.png` draws the app's icon and stops. The packaging script uses it.
@MainActor public enum IconExport {
    public static func runIfAsked(emblem: Emblem, palette: Palette) {
        let arguments = CommandLine.arguments
        guard arguments.count == 3, arguments[1] == "--export-icon" else { return }
        let renderer = ImageRenderer(content: AppIconView(emblem: emblem, palette: palette))
        guard let image = renderer.cgImage, let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
            FileHandle.standardError.write(Data("The icon could not be drawn.\n".utf8))
            exit(1)
        }
        do { try data.write(to: URL(fileURLWithPath: arguments[2])) } catch {
            FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
            exit(1)
        }
        exit(0)
    }
}
