// needs: swift
// run: swift test --package-path ClerkKit --filter TextSampleTests
//
// Acceptance tests of CLERK-002-T04. Protected: the developer does not change this file.
// Covers CLERK-002-R12, CLERK-002-R13, CLERK-002-R18, and the page list of CLERK-002-R17.
// Automates the page lists of CLERK-002-Q05 and CLERK-002-Q06.

import ClerkText
// Foundation is imported only for the toolchain: with the Command Line Tools 6.4,
// a test target that does not import Foundation cannot find the Swift Testing macros.
import Foundation
import Testing

@Suite struct TextSampleTests {

    struct Row: Sendable, CustomTestStringConvertible {
        let count: Int
        let firstPages: Int
        let workable: Bool
        let expected: [Int]

        var testDescription: String {
            "pages(count: \(count), firstPages: \(firstPages), workable: \(workable))"
        }
    }

    // MARK: - Examples

    static let shortRows: [Row] = [
        Row(count: 0, firstPages: 3, workable: true, expected: []),
        Row(count: 1, firstPages: 3, workable: true, expected: [1]),
        Row(count: 3, firstPages: 3, workable: true, expected: [1, 2, 3]),
        Row(count: 4, firstPages: 3, workable: true, expected: [1, 2, 3, 4]),
        Row(count: 4, firstPages: 3, workable: false, expected: [1, 2, 3, 4]),
    ]

    @Test(arguments: shortRows)
    func shortPdfsGiveAllPages(row: Row) {
        #expect(TextSample.pages(count: row.count, firstPages: row.firstPages, workable: row.workable) == row.expected)
    }

    static let workableRows: [Row] = [
        Row(count: 5, firstPages: 3, workable: true, expected: [1, 2, 3, 5]),
        Row(count: 40, firstPages: 3, workable: true, expected: [1, 2, 3, 40]),
        Row(count: 7, firstPages: 5, workable: true, expected: [1, 2, 3, 4, 5, 7]),
        Row(count: 10, firstPages: 0, workable: true, expected: [1, 10]),
        Row(count: 40, firstPages: 11, workable: true, expected: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 40]),
    ]

    @Test(arguments: workableRows)
    func workablePdfsGiveFirstPagesAndLastPage(row: Row) {
        #expect(TextSample.pages(count: row.count, firstPages: row.firstPages, workable: row.workable) == row.expected)
    }

    static let fallbackRows: [Row] = [
        Row(count: 7, firstPages: 3, workable: false, expected: [1, 2, 3, 4, 5, 6, 7]),
        Row(count: 7, firstPages: 5, workable: false, expected: [1, 2, 3, 4, 5, 6, 7]),
        Row(count: 40, firstPages: 3, workable: false, expected: [1, 2, 3, 35, 36, 37, 38, 39, 40]),
        Row(count: 12, firstPages: 1, workable: false, expected: [1, 7, 8, 9, 10, 11, 12]),
    ]

    @Test(arguments: fallbackRows)
    func fallbackGivesFirstPagesAndLastSixPages(row: Row) {
        #expect(TextSample.pages(count: row.count, firstPages: row.firstPages, workable: row.workable) == row.expected)
    }

    // MARK: - Property

    @Test func eachSampleIsOrderedUniqueAndInRange() {
        #expect(TextSample.firstPagesRange == 1...10)
        #expect(TextSample.fallbackLastPages == 6)

        var generator = SeededGenerator(seed: 0xC1E7_2004)
        for _ in 0..<2_000 {
            let count = Int.random(in: -5...600, using: &generator)
            let firstPages = Int.random(in: -2...14, using: &generator)
            let workable = Bool.random(using: &generator)
            let result = TextSample.pages(count: count, firstPages: firstPages, workable: workable)
            let input = "count \(count), firstPages \(firstPages), workable \(workable)"

            if count <= 0 {
                #expect(result.isEmpty, "\(input)")
                continue
            }

            let firstCount = min(max(firstPages, 1), 10)
            #expect(zip(result, result.dropFirst()).allSatisfy { $0 < $1 }, "strictly ascending: \(input)")
            #expect(result.allSatisfy { (1...count).contains($0) }, "in range: \(input)")
            #expect(Set(1...min(firstCount, count)).isSubset(of: Set(result)), "first pages: \(input)")
            #expect(result.last == count, "last page: \(input)")
            #expect(result.count <= firstCount + 6, "size limit: \(input)")
        }
    }
}

// MARK: - Test support

/// SplitMix64. A fixed seed gives the same inputs on each run.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}
