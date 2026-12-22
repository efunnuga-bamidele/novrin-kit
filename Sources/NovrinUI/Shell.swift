import SwiftUI

/// One entry in the sidebar.
public struct AppSection: Identifiable, Sendable {
    public let id, title: String
    public let emblem: Emblem
    public let palette: Palette
    /// Kept at the bottom of the sidebar.
    public let atBottom: Bool
    public init(_ id: String, _ title: String, emblem: Emblem, palette: Palette, atBottom: Bool = false) {
        self.id = id
        self.title = title
        self.emblem = emblem
        self.palette = palette
        self.atBottom = atBottom
    }
}

/// The window every Novrin app shares: coloured backdrop, sidebar of emblems, one page at a time.
public struct Shell<Page: View>: View {
    let sections: [AppSection]
    @Binding var current: String
    /// Folds the sidebar down to its emblems, to give a working page more room.
    let compact: Bool
    let page: (String) -> Page
    @Environment(\.accessibilityReduceMotion) private var calm

    public init(_ sections: [AppSection], current: Binding<String>, compact: Bool = false, @ViewBuilder page: @escaping (String) -> Page) {
        self.sections = sections
        self._current = current
        self.compact = compact
        self.page = page
    }

    private var section: AppSection { sections.first { $0.id == current } ?? sections[0] }

    public var body: some View {
        ZStack(alignment: .top) {
            Backdrop(section.palette)
            HStack(spacing: 0) {
                sidebar.frame(width: compact ? 84 : 230)
                page(section.id)
                    .id(section.id)
                    .transition(calm ? .opacity : .modifier(active: Blurred(amount: 1), identity: Blurred(amount: 0)))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.top, 44)
            }
            if compact {
                Text(section.title).font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
                    .frame(height: 44).allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .ignoresSafeArea()
        .foregroundStyle(.white)
        .tint(section.palette.bright)
        .environment(\.palette, section.palette)
        .environment(\.colorScheme, .dark)
        .animation(calm ? nil : .novrinPage, value: current)
        .animation(calm ? nil : .novrinSlide, value: compact)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(sections.filter { !$0.atBottom }) { entry($0) }
            Spacer()
            ForEach(sections.filter(\.atBottom)) { entry($0) }
        }
        .padding(EdgeInsets(top: 62, leading: 16, bottom: 16, trailing: 16))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Sections")
    }

    private func entry(_ s: AppSection) -> some View {
        let on = s.id == section.id
        return Button { current = s.id } label: {
            HStack(spacing: 14) {
                EmblemView(s.emblem).frame(width: 26, height: 26)
                    .saturation(on ? 1 : 0).brightness(on ? 0 : 0.12).opacity(on ? 1 : 0.85).scaleEffect(on ? 1.12 : 1)
                if !compact { Text(s.title).font(.system(size: 15, weight: .medium)).lineLimit(1) }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background(.white.opacity(on ? 0.1 : 0), in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white.opacity(on ? 0.12 : 0)))
        }
        .buttonStyle(PressStyle(scale: 0.97))
        .help(s.title)
        .accessibilityLabel(s.title)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

private struct Blurred: ViewModifier {
    let amount: Double
    func body(content: Content) -> some View { content.opacity(1 - amount).blur(radius: 14 * amount).offset(y: 8 * amount) }
}
