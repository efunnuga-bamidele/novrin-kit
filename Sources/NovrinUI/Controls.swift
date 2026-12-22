import SwiftUI

/// The round button at the bottom of a page: the one thing to do next.
public struct GoButton: View {
    let title: String
    let action: () -> Void
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.isEnabled) private var enabled
    @State private var hovering = false

    public init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(title).font(.system(size: 16, weight: .medium)).multilineTextAlignment(.center)
                .frame(width: 86, height: 86)
                .background {
                    Circle().fill(RadialGradient(colors: [palette.bright.mixed(with: palette.main, 0.3), palette.main, palette.deep],
                                                 center: .init(x: 0.5, y: 0.12), startRadius: 0, endRadius: 80))
                        .overlay(Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.6), .clear], startPoint: .top, endPoint: .center)))
                }
                .overlay(Circle().strokeBorder(.white.opacity(0.55), lineWidth: 1.5).padding(-6))
        }
        .buttonStyle(PressStyle(scale: 0.94))
        .scaleEffect(hovering && enabled ? 1.05 : 1)
        .saturation(enabled ? 1 : 0.5).brightness(enabled ? 0 : -0.1)
        .background {
            Circle().fill(AngularGradient(colors: [palette.bright, Color(hex: 0xFF7A6B), palette.main, Color(hex: 0x7A8BFF), palette.bright], center: .center))
                .padding(-22).blur(radius: 24).opacity(enabled ? 0.5 : 0.2).accessibilityHidden(true)
        }
        .onHover { hovering = $0 }
        .animation(calm ? nil : .novrinPop, value: hovering)
        .frame(width: 100, height: 100)
    }
}

extension Color {
    /// `amount` of `other` mixed in.
    func mixed(with other: Color, _ amount: Double) -> Color {
        let a = NSColor(self).usingColorSpace(.sRGB) ?? .white, b = NSColor(other).usingColorSpace(.sRGB) ?? .white
        func mix(_ x: CGFloat, _ y: CGFloat) -> Double { Double(x) * (1 - amount) + Double(y) * amount }
        return Color(.sRGB, red: mix(a.redComponent, b.redComponent), green: mix(a.greenComponent, b.greenComponent), blue: mix(a.blueComponent, b.blueComponent))
    }
}

struct PressStyle: ButtonStyle {
    var scale = 0.95
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? scale : 1).animation(.novrinPop, value: configuration.isPressed).contentShape(Rectangle())
    }
}

/// The small glass button used in cards.
public struct ChipButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @State private var hovering = false
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold)).lineLimit(1).foregroundStyle(.white)
            .padding(.horizontal, 14).frame(height: 30)
            .background(.white.opacity(hovering ? 0.28 : 0.16), in: .rect(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(.white.opacity(0.16)))
            .scaleEffect(configuration.isPressed ? 0.95 : 1).opacity(enabled ? 1 : 0.45)
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.15), value: hovering)
    }
}
public extension ButtonStyle where Self == ChipButtonStyle { static var chip: ChipButtonStyle { ChipButtonStyle() } }

/// A glass card, with an emblem looking in from the corner.
public struct Card<Content: View>: View {
    let title: String?
    let emblem: Emblem?
    let content: Content
    public init(_ title: String? = nil, emblem: Emblem? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.emblem = emblem
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title { Text(title).font(.system(size: 13)).foregroundStyle(.white.opacity(0.75)).accessibilityAddTraits(.isHeader) }
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(alignment: .topTrailing) {
            if let emblem { EmblemView(emblem).frame(width: 112).offset(x: 22, y: -30) }
        }
        .background(LinearGradient(colors: [.white.opacity(0.14), .white.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(.rect(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Tone.edge))
    }
}

/// A section's start page: a large emblem beside what the section does.
public struct IntroPage<Extra: View>: View {
    let emblem: Emblem
    let title, tagline: String
    let features: [String]
    let extra: Extra
    @Environment(\.palette) private var palette

    public init(_ emblem: Emblem, title: String, tagline: String, features: [String], @ViewBuilder extra: () -> Extra = { EmptyView() }) {
        self.emblem = emblem
        self.title = title
        self.tagline = tagline
        self.features = features
        self.extra = extra()
    }

    public var body: some View {
        HStack(spacing: 60) {
            EmblemView(emblem, moving: true).frame(minWidth: 200, idealWidth: 310, maxWidth: 330)
                .background { Circle().fill(RadialGradient(colors: [palette.bright.opacity(0.33), .clear], center: .center, startRadius: 0, endRadius: 230)).padding(-70) }
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.system(size: 44, weight: .light)).padding(.bottom, 12).accessibilityAddTraits(.isHeader)
                Text(tagline).font(.system(size: 18, weight: .light)).foregroundStyle(Tone.secondary).padding(.bottom, 26).fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(features, id: \.self) { feature in
                        HStack(spacing: 18) {
                            Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy)).frame(width: 26, height: 26)
                                .background(LinearGradient(colors: [palette.bright, palette.main], startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 9))
                                .accessibilityHidden(true)
                            Text(feature).font(.system(size: 15, weight: .semibold))
                        }
                    }
                }
                .padding(.bottom, 22)
                extra
            }
            .frame(maxWidth: 400, alignment: .leading)
        }
        .padding(.horizontal, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The light working surface for lists, as in Memory Guard's review screen.
public struct PaperPanel<Content: View>: View {
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var body: some View {
        content
            .foregroundStyle(Tone.ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Tone.paper)
            .clipShape(.rect(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.4), radius: 30, y: 12)
            .environment(\.colorScheme, .light)
    }
}

/// The button for the light panel.
public struct PaperButton: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold)).padding(.horizontal, 14).frame(height: 32)
            .background(configuration.isPressed ? Tone.rule : .white, in: .rect(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color(hex: 0xDDD6EA))).opacity(enabled ? 1 : 0.45)
    }
}

/// One labelled setting in a card.
public struct SettingRow<Control: View>: View {
    let title: String
    let note: String?
    let control: Control
    public init(_ title: String, note: String? = nil, @ViewBuilder control: () -> Control) {
        self.title = title
        self.note = note
        self.control = control()
    }
    public var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .medium))
                if let note { Text(note).font(.system(size: 12)).foregroundStyle(Tone.secondary).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 8)
            control
        }
        .frame(minHeight: 40)
    }
}

/// The page heading used above results and settings.
public struct PageHead: View {
    let title: String
    let note: String?
    public init(_ title: String, note: String? = nil) {
        self.title = title
        self.note = note
    }
    public var body: some View {
        VStack(spacing: 6) {
            Text(title).font(.system(size: 28)).accessibilityAddTraits(.isHeader)
            if let note { Text(note).foregroundStyle(Tone.secondary) }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }
}
