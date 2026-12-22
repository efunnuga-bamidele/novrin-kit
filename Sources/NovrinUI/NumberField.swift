import SwiftUI

/// A field for one number. The value follows every keystroke that makes a number in range; on leaving, the field
/// shows the value in use again.
public struct NumberField: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let unit: String?
    let width: CGFloat
    @State private var text = ""
    @FocusState private var focused: Bool

    public init(_ label: String, value: Binding<Double>, in range: ClosedRange<Double>, unit: String? = nil, width: CGFloat = 72) {
        self.label = label
        self._value = value
        self.range = range
        self.unit = unit
        self.width = width
    }

    private var valid: Bool { Self.parse(text).map(range.contains) ?? false }

    public var body: some View {
        HStack(spacing: 5) {
            TextField(label, text: $text).labelsHidden().textFieldStyle(.plain).multilineTextAlignment(.trailing).monospacedDigit()
                .focused($focused)
                .padding(.horizontal, 8).frame(width: width, height: 28)
                .background(Color.primary.opacity(0.07), in: .rect(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(focused && !valid ? Color.red : Color.primary.opacity(focused ? 0.45 : 0.16)))
                .accessibilityLabel(unit.map { "\(label), \($0)" } ?? label)
            if let unit { Text(unit).font(.system(size: 12)).opacity(0.7).fixedSize() }
        }
        .onAppear { text = Self.format(value) }
        .onChange(of: text) { if focused, let new = Self.parse(text), range.contains(new), new != value { value = new } }
        .onChange(of: value) { if !focused { text = Self.format(value) } }
        .onChange(of: focused) { if !focused { text = Self.format(value) } }
    }

    static func format(_ x: Double, locale: Locale = .current) -> String {
        x.formatted(.number.grouping(.never).precision(.fractionLength(0...2)).locale(locale))
    }

    /// Takes the user's own decimal sign, and a point as well.
    static func parse(_ s: String, locale: Locale = .current) -> Double? {
        let t = s.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty, t.allSatisfy({ $0.isASCII && $0.isNumber || "-.,".contains($0) }) else { return nil }
        return Double(t.replacingOccurrences(of: locale.decimalSeparator ?? ".", with: "."))
    }
}
