// needs: swift
// run: swift test --package-path ClerkKit --filter ProfileNameTests
//
// Acceptance tests of CLERK-001-T01. Protected: the developer does not change this file.
// Covers CLERK-001-R03. Automates CLERK-001-Q02.

import ClerkModel
import Foundation
import Testing

@Suite struct ProfileNameTests {

    // MARK: - Examples

    @Test func emptyNamesAreRefused() {
        for raw in ["", "   ", "\n\t"] {
            #expect(throws: ProfileNameError.empty) {
                try ProfileName.validate(raw, existingNames: [])
            }
        }
        #expect(ProfileNameError.empty.message == "Enter a profile name.")
    }

    @Test func lengthLimitIs40Characters() throws {
        let forty = String(repeating: "a", count: 40)
        let fortyOne = String(repeating: "a", count: 41)
        let paddedForty = " " + String(repeating: "b", count: 40) + " "

        #expect(try ProfileName.validate(forty, existingNames: []) == forty)
        #expect(throws: ProfileNameError.tooLong(count: 41)) {
            try ProfileName.validate(fortyOne, existingNames: [])
        }
        #expect(ProfileNameError.tooLong(count: 41).message == "The name can have 40 characters or fewer.")
        #expect(try ProfileName.validate(paddedForty, existingNames: []) == String(repeating: "b", count: 40))
    }

    @Test func duplicatesIgnoreCaseAndNamesAreTrimmed() throws {
        let existing = ["Personal"]
        for raw in ["personal", "PERSONAL "] {
            #expect(throws: ProfileNameError.duplicate(existing: "Personal")) {
                try ProfileName.validate(raw, existingNames: existing)
            }
        }
        #expect(
            ProfileNameError.duplicate(existing: "Personal").message
                == "A profile named \"Personal\" already exists."
        )
        #expect(try ProfileName.validate(" Work ", existingNames: existing) == "Work")
    }

    // MARK: - Property

    @Test func eachNameIsAcceptedOnlyInsideTheLimits() {
        var generator = SeededGenerator(seed: 0xC1E7_0001)
        let alphabet = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789é")

        for _ in 0..<500 {
            let coreLength = Int.random(in: 1...100, using: &generator)
            let core = String((0..<coreLength).map { _ in alphabet.randomElement(using: &generator) ?? "a" })
            let before = String(repeating: " ", count: Int.random(in: 0...3, using: &generator))
            let after = String(repeating: " ", count: Int.random(in: 0...3, using: &generator))
            let raw = before + core + after

            if coreLength <= 40 {
                let saved = try? ProfileName.validate(raw, existingNames: [])
                #expect(saved == core, "raw: \(raw.debugDescription)")
            } else {
                #expect(throws: ProfileNameError.tooLong(count: coreLength)) {
                    try ProfileName.validate(raw, existingNames: [])
                }
            }
        }
    }
}

// MARK: - Test support

/// SplitMix64. A fixed seed gives the same names on each run.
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
