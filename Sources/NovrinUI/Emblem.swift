import SwiftUI

/// A glass emblem: a thick tinted body with a floating white glyph. Drawn on a 240 × 240 canvas, as in Memory Guard.
public struct Emblem: Sendable {
    public struct Mark: Sendable {
        let path: Path
        let stroke: Double?
        let opacity: Double
        public init(_ svg: String, stroke: Double? = nil, opacity: Double = 1) {
            path = Emblem.path(svg)
            self.stroke = stroke
            self.opacity = opacity
        }
    }

    let light, middle, dark: Color
    let body: Path
    let marks: [Mark]

    public init(light: UInt32, middle: UInt32, dark: UInt32, body: String, marks: [Mark]) {
        self.light = Color(hex: light)
        self.middle = Color(hex: middle)
        self.dark = Color(hex: dark)
        self.body = Emblem.path(body)
        self.marks = marks
    }

    /// Emblems are written in the source, so a bad path is a mistake to catch the first time it is drawn.
    fileprivate static func path(_ svg: String) -> Path {
        guard let path = SVGPath.parse(svg) else { preconditionFailure("Not an SVG path: \(svg)") }
        return path
    }

    public static let drop = "M120 18C136 52 204 92 204 142c0 42-36 72-84 72s-84-30-84-72C36 92 104 52 120 18Z"
    public static let circle = "M120 22C174 22 214 62 214 116S174 210 120 210 26 170 26 116 66 22 120 22Z"
    public static let diamond = "M100 30a28 28 0 0 1 40 0l70 70a28 28 0 0 1 0 40l-70 70a28 28 0 0 1-40 0l-70-70a28 28 0 0 1 0-40Z"
    public static let square = "M72 24h96a48 48 0 0 1 48 48v96a48 48 0 0 1-48 48H72a48 48 0 0 1-48-48V72a48 48 0 0 1 48-48Z"
    public static let folded = "M62 36h96l48 46v92a30 30 0 0 1-30 30H62a30 30 0 0 1-30-30V66a30 30 0 0 1 30-30Z"
    public static let dome = "M34 150C34 88 72 40 120 40s86 48 86 110c0 28-14 46-36 46H70c-22 0-36-18-36-46Z"

    /// Settings, the same in every app.
    public static let settings = Emblem(light: 0xA5BDFF, middle: 0x3554D1, dark: 0x16206B, body: circle, marks: [
        Mark("M72 92h96M72 140h96", stroke: 11),
        Mark("M104 76a16 16 0 1 0 .1 0ZM140 124a16 16 0 1 0 .1 0Z"),
    ])
}

public struct EmblemView: View {
    let emblem: Emblem
    let moving: Bool
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var watched = false

    public init(_ emblem: Emblem, moving: Bool = false) {
        self.emblem = emblem
        self.moving = moving
    }

    public var body: some View {
        Group {
            if moving, !calm {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: !watched)) { frame in
                    let t = frame.date.timeIntervalSinceReferenceDate
                    drawing(glyph: -1.5 + 4.5 * sin(t * .pi / 3.4), sheen: sheen(t))
                        .rotationEffect(.degrees(0.1 + 1.1 * sin(t * .pi / 5)))
                        .offset(y: -1 + 6 * sin(t * .pi / 5))
                }
                .background(WindowWatcher(watched: $watched))
            } else {
                drawing(glyph: 0, sheen: nil)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// A band of light crosses the glass once every six seconds.
    private func sheen(_ t: Double) -> Double? {
        let phase = t.truncatingRemainder(dividingBy: 6) / 6
        return phase > 0.55 ? (phase - 0.55) / 0.45 : nil
    }

    private func drawing(glyph lift: Double, sheen: Double?) -> some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 240, y: size.height / 240)
            let body = emblem.body
            func line(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ stops: [Gradient.Stop]) -> GraphicsContext.Shading {
                .linearGradient(Gradient(stops: stops), startPoint: CGPoint(x: x0, y: y0), endPoint: CGPoint(x: x1, y: y1))
            }
            // The thickness below, then the tinted glass
            var under = context
            under.translateBy(x: 0, y: 11)
            under.fill(body, with: .color(emblem.dark.opacity(0.85)))
            context.fill(body, with: line(60, 20, 170, 215, [.init(color: emblem.light.opacity(0.92), location: 0), .init(color: emblem.middle.opacity(0.95), location: 0.45), .init(color: emblem.dark, location: 1)]))
            // Light from above
            var glass = context
            glass.clip(to: body)
            glass.fill(Path(ellipseIn: CGRect(x: 8, y: -40, width: 224, height: 140)),
                       with: .radialGradient(Gradient(colors: [.white.opacity(0.62), .white.opacity(0)]), center: CGPoint(x: 120, y: -30), startRadius: 0, endRadius: 125))
            if let sheen {
                glass.translateBy(x: -110 + 440 * sheen, y: 0)
                glass.rotate(by: .degrees(18))
                glass.fill(Path(CGRect(x: 0, y: -60, width: 54, height: 360)), with: .color(.white.opacity(0.2)))
            }
            context.stroke(body, with: line(30, 20, 210, 215, [.init(color: .white.opacity(0.95), location: 0), .init(color: .white.opacity(0.12), location: 0.4), .init(color: emblem.light.opacity(0.8), location: 1)]), lineWidth: 3)
            // The glyph floats above it
            context.translateBy(x: 0, y: lift)
            context.addFilter(.shadow(color: emblem.dark.opacity(0.75), radius: 8, y: 9))
            context.drawLayer { layer in
                for mark in emblem.marks {
                    var one = layer
                    one.opacity = mark.opacity
                    let ink = line(120, 66, 120, 176, [.init(color: .white, location: 0), .init(color: emblem.light, location: 1)])
                    if let width = mark.stroke {
                        one.stroke(mark.path, with: ink, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
                    } else {
                        one.fill(mark.path, with: ink, style: FillStyle(eoFill: true))
                    }
                }
            }
        }
    }
}

/// The app's icon: its emblem on a dark rounded square, with Apple's margins.
public struct AppIconView: View {
    let emblem: Emblem
    let palette: Palette
    public init(emblem: Emblem, palette: Palette) {
        self.emblem = emblem
        self.palette = palette
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 185, style: .continuous)
                .fill(LinearGradient(colors: [palette.deep, palette.dark], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 185, style: .continuous)
                    .fill(EllipticalGradient(colors: [palette.main, palette.main.opacity(0)], center: .init(x: 0.35, y: 0.25), endRadiusFraction: 0.7)))
                .overlay(RoundedRectangle(cornerRadius: 185, style: .continuous).strokeBorder(.white.opacity(0.18), lineWidth: 4))
                .frame(width: 824, height: 824)
            EmblemView(emblem).frame(width: 580, height: 580)
        }
        .frame(width: 1024, height: 1024)
    }
}

/// True while the window can be seen and its app is the active one. SwiftUI goes on animating in a closed window,
/// which costs a menu-bar app battery all day.
private struct WindowWatcher: NSViewRepresentable {
    @Binding var watched: Bool

    func makeNSView(context: Context) -> Watcher { Watcher() }
    func updateNSView(_ view: Watcher, context: Context) { view.report = { [$watched] now in if $watched.wrappedValue != now { $watched.wrappedValue = now } } }

    final class Watcher: NSView {
        var report: (Bool) -> Void = { _ in }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            let center = NotificationCenter.default
            center.removeObserver(self)
            guard let window else { return }
            center.addObserver(self, selector: #selector(look), name: NSWindow.didChangeOcclusionStateNotification, object: window)
            for name in [NSApplication.didBecomeActiveNotification, NSApplication.didResignActiveNotification] { center.addObserver(self, selector: #selector(look), name: name, object: nil) }
            // Not during SwiftUI's own update
            DispatchQueue.main.async { [weak self] in self?.look() }
        }

        @objc private func look() { report(NSApp.isActive && window?.occlusionState.contains(.visible) == true) }
    }
}
