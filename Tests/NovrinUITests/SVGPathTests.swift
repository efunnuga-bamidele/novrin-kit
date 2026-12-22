import SwiftUI
import Testing
@testable import NovrinUI

@Suite struct SVGPathTests {
    private func box(_ s: String) -> CGRect? { SVGPath.parse(s)?.boundingRect }

    @Test func linesAndRelativeMoves() {
        #expect(box("M10 10h20v30H10Z") == CGRect(x: 10, y: 10, width: 20, height: 30))
        #expect(box("m10,10 20 0 0 30-20 0z") == CGRect(x: 10, y: 10, width: 20, height: 30))
    }

    @Test func arcsMakeACircle() throws {
        let r = try #require(box("M100 50a50 50 0 1 1-100 0 50 50 0 1 1 100 0Z"))
        #expect(abs(r.minX) < 0.1 && abs(r.minY) < 0.1 && abs(r.width - 100) < 0.2 && abs(r.height - 100) < 0.2)
    }

    @Test func arcDirectionFollowsTheSweepFlag() throws {
        #expect(try #require(box("M0 0A10 10 0 0 1 20 0")).minY < -9.9)
        #expect(try #require(box("M0 0A10 10 0 0 0 20 0")).maxY > 9.9)
        #expect(try #require(box("M0 0A10 10 0 0120 0")).minY < -9.9)
    }

    @Test func refusesWhatIsNotAPath() {
        for bad in ["10 10", "M10", "M0 0 X", "M0 0L5", "M0 0Z5 5"] { #expect(SVGPath.parse(bad) == nil, "\(bad)") }
    }
}
