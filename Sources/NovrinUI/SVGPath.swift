import SwiftUI

/// Reads the path language of SVG (`M L H V C S Q T A Z`, absolute and relative) into a SwiftUI path.
public enum SVGPath {
    /// nil when the text is not a valid path.
    public static func parse(_ text: String) -> Path? {
        var reader = Reader(text)
        var path = Path()
        var at = CGPoint.zero, start = CGPoint.zero
        var lastCubic: CGPoint?, lastQuad: CGPoint?
        var command: Character?

        while !reader.atEnd {
            if let next = reader.command() { command = next } else if command == nil || command == "Z" || command == "z" { return nil }
            guard let c = command else { return nil }
            let relative = c.isLowercase
            func point() -> CGPoint? {
                guard let x = reader.number(), let y = reader.number() else { return nil }
                return relative ? CGPoint(x: at.x + x, y: at.y + y) : CGPoint(x: x, y: y)
            }
            var cubic: CGPoint?, quad: CGPoint?
            switch c.uppercased() {
            case "M":
                guard let p = point() else { return nil }
                path.move(to: p); at = p; start = p
                command = relative ? "l" : "L"            // further pairs after a move are lines
            case "L":
                guard let p = point() else { return nil }
                path.addLine(to: p); at = p
            case "H":
                guard let x = reader.number() else { return nil }
                at.x = relative ? at.x + x : x; path.addLine(to: at)
            case "V":
                guard let y = reader.number() else { return nil }
                at.y = relative ? at.y + y : y; path.addLine(to: at)
            case "C", "S":
                let first: CGPoint
                if c.uppercased() == "C" { guard let p = point() else { return nil }; first = p } else { first = mirror(lastCubic, at) }
                guard let second = point(), let end = point() else { return nil }
                path.addCurve(to: end, control1: first, control2: second); at = end; cubic = second
            case "Q", "T":
                let control: CGPoint
                if c.uppercased() == "Q" { guard let p = point() else { return nil }; control = p } else { control = mirror(lastQuad, at) }
                guard let end = point() else { return nil }
                path.addQuadCurve(to: end, control: control); at = end; quad = control
            case "A":
                guard let rx = reader.number(), let ry = reader.number(), let turn = reader.number(),
                      let large = reader.flag(), let sweep = reader.flag(), let end = point() else { return nil }
                arc(&path, from: at, to: end, rx: rx, ry: ry, turn: turn * .pi / 180, large: large, sweep: sweep); at = end
            case "Z":
                path.closeSubpath(); at = start
            default: return nil
            }
            lastCubic = cubic; lastQuad = quad
        }
        return path
    }

    private static func mirror(_ control: CGPoint?, _ at: CGPoint) -> CGPoint {
        control.map { CGPoint(x: 2 * at.x - $0.x, y: 2 * at.y - $0.y) } ?? at
    }

    /// SVG gives an arc by its end points; this finds the centre (SVG 1.1, appendix F.6) and draws it as curves.
    private static func arc(_ path: inout Path, from a: CGPoint, to b: CGPoint, rx: Double, ry: Double, turn: Double, large: Bool, sweep: Bool) {
        var rx = abs(rx), ry = abs(ry)
        guard rx > 0, ry > 0, a != b else { path.addLine(to: b); return }
        let c = cos(turn), s = sin(turn)
        let dx = (a.x - b.x) / 2, dy = (a.y - b.y) / 2
        let x = c * dx + s * dy, y = -s * dx + c * dy
        let grow = x * x / (rx * rx) + y * y / (ry * ry)
        if grow > 1 { rx *= grow.squareRoot(); ry *= grow.squareRoot() }
        let below = rx * rx * y * y + ry * ry * x * x
        let k = (large == sweep ? -1.0 : 1.0) * (max(0, rx * rx * ry * ry - below) / below).squareRoot()
        let cx = k * rx * y / ry, cy = -k * ry * x / rx
        let centre = CGPoint(x: c * cx - s * cy + (a.x + b.x) / 2, y: s * cx + c * cy + (a.y + b.y) / 2)
        let from = atan2((y - cy) / ry, (x - cx) / rx)
        var sweepAngle = atan2((-y - cy) / ry, (-x - cx) / rx) - from
        if sweep, sweepAngle < 0 { sweepAngle += 2 * .pi } else if !sweep, sweepAngle > 0 { sweepAngle -= 2 * .pi }

        let steps = max(1, Int((abs(sweepAngle) / (.pi / 2)).rounded(.up)))
        let step = sweepAngle / Double(steps), pull = 4 / 3 * tan(step / 4)
        func place(_ u: Double, _ v: Double) -> CGPoint {
            CGPoint(x: centre.x + c * rx * u - s * ry * v, y: centre.y + s * rx * u + c * ry * v)
        }
        for i in 0..<steps {
            let t = from + Double(i) * step, u = t + step
            let end = i == steps - 1 ? b : place(cos(u), sin(u))
            path.addCurve(to: end, control1: place(cos(t) - pull * sin(t), sin(t) + pull * cos(t)),
                          control2: place(cos(u) + pull * sin(u), sin(u) - pull * cos(u)))
        }
    }

    private struct Reader {
        private let text: [Character]
        private var i = 0
        init(_ s: String) { text = Array(s) }

        private mutating func skip() { while i < text.count, text[i].isWhitespace || text[i] == "," { i += 1 } }
        var atEnd: Bool { mutating get { skip(); return i >= text.count } }

        mutating func command() -> Character? {
            skip()
            guard i < text.count, text[i].isLetter else { return nil }
            defer { i += 1 }
            return text[i]
        }

        /// Arc flags are one digit and may touch the next number: `0 11.5.2`.
        mutating func flag() -> Bool? {
            skip()
            guard i < text.count, text[i] == "0" || text[i] == "1" else { return nil }
            defer { i += 1 }
            return text[i] == "1"
        }

        mutating func number() -> Double? {
            skip()
            let begin = i
            var dot = false
            if i < text.count, text[i] == "-" || text[i] == "+" { i += 1 }
            while i < text.count, text[i].isASCII, text[i].isNumber || (text[i] == "." && !dot) {
                if text[i] == "." { dot = true }
                i += 1
            }
            return Double(String(text[begin..<i]))
        }
    }
}
