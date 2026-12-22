import SwiftUI

public extension Color {
    /// `Color(hex: 0xC02BD0)`
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

/// The colours of one section. Every section of a Novrin app has its own, and the whole window takes them.
public struct Palette: Equatable, Sendable {
    /// `main` fills, `deep` and `dark` are what it fades into, `bright` lights edges and glows.
    public let main, deep, dark, bright: Color

    public init(main: UInt32, deep: UInt32, dark: UInt32, bright: UInt32) {
        self.main = Color(hex: main)
        self.deep = Color(hex: deep)
        self.dark = Color(hex: dark)
        self.bright = Color(hex: bright)
    }

    // The sections of Memory Guard for Mac, 1.3.0.
    public static let magenta = Palette(main: 0xA527C9, deep: 0x4A149A, dark: 0x10063A, bright: 0xFF9DF2)
    public static let green = Palette(main: 0x3F9A4A, deep: 0x1D6438, dark: 0x0B2C1B, bright: 0xB6FF9A)
    public static let pink = Palette(main: 0xC0286F, deep: 0x7C1650, dark: 0x35071F, bright: 0xFF9CCB)
    public static let orange = Palette(main: 0xD26A1D, deep: 0x8F3512, dark: 0x3A1207, bright: 0xFFD67A)
    public static let blue = Palette(main: 0x2A7FDC, deep: 0x1C3F9F, dark: 0x0B1746, bright: 0x9FDCFF)
    public static let teal = Palette(main: 0x2AA195, deep: 0x14616B, dark: 0x072A35, bright: 0x9FFFF0)
    public static let violet = Palette(main: 0x6A3FE6, deep: 0x3A1A9E, dark: 0x120738, bright: 0xC9B6FF)
    public static let indigo = Palette(main: 0x3554D1, deep: 0x1C2A7C, dark: 0x0A0E25, bright: 0xA5BDFF)
}

public enum Tone {
    public static let secondary = Color.white.opacity(0.68)
    public static let tertiary = Color.white.opacity(0.6)
    public static let edge = Color.white.opacity(0.14)
    public static let warning = Color(hex: 0xFFC857)
    public static let failure = Color(hex: 0xFFD0C8)
    // On the light panel
    public static let ink = Color(hex: 0x1D1930)
    public static let inkSecondary = Color(hex: 0x6D6680)
    public static let paper = Color(hex: 0xFBFAFD)
    public static let rule = Color(hex: 0xE9E5F1)
}

public extension Animation {
    static let novrinPage = Animation.timingCurve(0.2, 0.8, 0.3, 1, duration: 0.5)
    static let novrinSlide = Animation.timingCurve(0.3, 0.9, 0.3, 1, duration: 0.55)
    static let novrinPop = Animation.timingCurve(0.3, 1.6, 0.5, 1, duration: 0.35)
}

private struct PaletteKey: EnvironmentKey { static let defaultValue = Palette.indigo }
public extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

/// The window's background: light from the upper left, a second pool lower right.
public struct Backdrop: View {
    let palette: Palette
    public init(_ palette: Palette) { self.palette = palette }

    public var body: some View {
        ZStack {
            LinearGradient(colors: [palette.deep, palette.dark], startPoint: .init(x: 0, y: 0.2), endPoint: .init(x: 1, y: 0.8))
            EllipticalGradient(colors: [palette.main.opacity(0.55), palette.main.opacity(0)], center: .init(x: 0.95, y: 1), startRadiusFraction: 0, endRadiusFraction: 0.6)
            EllipticalGradient(colors: [palette.main, palette.main.opacity(0)], center: .init(x: 0.3, y: 0.32), startRadiusFraction: 0, endRadiusFraction: 0.56)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
