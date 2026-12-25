// needs: swift
// run: swift test --package-path ClerkKit --filter LineRecognizerTests
//
// Acceptance tests of CLERK-014-T04. Protected: the developer does not change this file.
// Covers the line places of CLERK-014-R05. Vision runs on this Mac.

import ClerkText
import CoreGraphics
import Foundation
import Testing

@Suite struct LineRecognizerTests {

    @Test func eachLineHasItsTextAndPlace() throws {
        let image = try ScanSample.image(dpi: 150, color: false, lines: ["Citizens Bank", "Statement of account"])

        let lines = try VisionLineRecognizer().recognizeLines(in: image)

        #expect(lines.count == 2)
        let first = try #require(lines.first)
        #expect(first.text == "Citizens Bank")
        #expect(lines.last?.text == "Statement of account")
        let unit = CGRect(x: 0, y: 0, width: 1, height: 1)
        #expect(lines.allSatisfy { unit.contains($0.box) && $0.box.width > 0 && $0.box.height > 0 })
        // The first line is at the top of the page: one inch down on an 11-inch page, with the origin at the bottom.
        #expect(first.box.minY > 0.85 && first.box.minY < 0.95)
        #expect(first.box.minX > 0.1 && first.box.minX < 0.14)
        #expect(lines[0].box.minY > lines[1].box.minY)
    }

    @Test func anImageWithNoTextHasNoLines() throws {
        let image = try ScanSample.image(dpi: 72, color: false, lines: [])
        #expect(try VisionLineRecognizer().recognizeLines(in: image).isEmpty)
    }
}
