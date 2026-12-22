import AppKit
import SwiftUI
import Testing
@testable import NovrinUI

@Suite @MainActor struct AppWindowTests {
    /// SwiftUI once set the smallest size back to nothing as soon as the window was laid out.
    @Test func theSmallestSizeStays() async throws {
        let w = AppWindow.make(title: "Test \(UUID().uuidString)", minimum: NSSize(width: 500, height: 400), content: Text("Hello").frame(maxWidth: .infinity, maxHeight: .infinity))
        defer { NSWindow.removeFrame(usingName: w.title) }
        for _ in 0..<5 {
            w.setContentSize(NSSize(width: 700 + CGFloat.random(in: 0...9), height: 500))
            w.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(w.contentMinSize == NSSize(width: 500, height: 400))
        #expect(w.contentView?.subviews.first?.frame.size == w.contentView?.bounds.size)
    }
}
