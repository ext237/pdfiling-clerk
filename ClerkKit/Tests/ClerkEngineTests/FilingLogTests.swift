// needs: swift
// run: swift test --package-path ClerkKit --filter FilingLogTests
//
// Acceptance tests of CLERK-004-T01. Protected: the developer does not change this file.
// Covers CLERK-004-R21, CLERK-004-R24, CLERK-004-R28, CLERK-004-R29, CLERK-004-R30, CLERK-004-R31, CLERK-004-R32,
// CLERK-004-S04, CLERK-004-S05.
// Automates CLERK-004-Q11 step 1, CLERK-004-Q12, CLERK-004-S04 (one record), and CLERK-004-S05 (read only).
// Each test uses a new temporary folder as the ingest folder.

import ClerkEngine
import ClerkModel
import Darwin
import Foundation
import Testing

@Suite struct FilingLogTests {

    static let operationID = UUID(uuid: (0x6F, 0x96, 0x19, 0xFF, 0x8B, 0x86, 0xD0, 0x11, 0xB4, 0x2D, 0x00, 0xC0, 0x4F, 0xC9, 0x64, 0xFF))
    static let timestamp = Date(timeIntervalSince1970: 1_797_775_387)  // 2026-12-20T14:03:07Z
    static let utc = TimeZone(secondsFromGMT: 0) ?? .gmt

    static var intent: LogRecord {
        LogRecord(
            operationID: operationID, timestamp: timestamp, recordType: .intent,
            sourcePath: "/In/a.pdf", sourceFingerprint: "ab12", plannedDestination: "/Archive/Banks/a.pdf")
    }

    static var result: LogRecord {
        LogRecord(
            operationID: operationID, timestamp: timestamp, recordType: .result,
            sourcePath: "/In/a.pdf", sourceFingerprint: "ab12", finalDestination: "/Archive/Banks/a.pdf",
            outcome: .filed, reason: "Closing date found.")
    }

    // Each record is one sorted JSON line. A new record starts on a new line after an incomplete last line.
    @Test func appendWritesOneJsonLinePerRecord() throws {
        let folder = try LogTestFolder()
        defer { folder.remove() }
        let logURL = folder.url.appendingPathComponent("pdf-sort-log.jsonl")
        try Data("{\"operation_id\":\"broken".utf8).write(to: logURL)

        let log = try FilingLog(ingestFolder: folder.url, timeZone: Self.utc)
        try log.append(Self.intent)
        try log.append(Self.result)
        log.close()

        let expected =
            "{\"operation_id\":\"broken\n"
            + "{\"operation_id\":\"6F9619FF-8B86-D011-B42D-00C04FC964FF\",\"planned_destination\":\"/Archive/Banks/a.pdf\","
            + "\"record_type\":\"intent\",\"source_fingerprint\":\"ab12\",\"source_path\":\"/In/a.pdf\","
            + "\"timestamp\":\"2026-12-20T14:03:07Z\"}\n"
            + "{\"final_destination\":\"/Archive/Banks/a.pdf\",\"operation_id\":\"6F9619FF-8B86-D011-B42D-00C04FC964FF\","
            + "\"outcome\":\"filed\",\"reason\":\"Closing date found.\",\"record_type\":\"result\","
            + "\"source_fingerprint\":\"ab12\",\"source_path\":\"/In/a.pdf\",\"timestamp\":\"2026-12-20T14:03:07Z\"}\n"
        #expect(try String(contentsOf: logURL, encoding: .utf8) == expected)
        #expect(log.fileURL.lastPathComponent == "pdf-sort-log.jsonl")
        #expect(try FilingLog.read(ingestFolder: folder.url) == LogReadResult(records: [Self.intent, Self.result], skippedLines: 1))
    }

    // Rule: the reader never stops on a bad line. It skips each complete line that is not a record,
    // and ignores an incomplete last line.
    @Test func readerSkipsBadLinesAndNeverStops() throws {
        let folder = try LogTestFolder()
        defer { folder.remove() }
        let log = try FilingLog(ingestFolder: folder.url, timeZone: Self.utc)
        try log.append(Self.intent)
        log.close()
        let logURL = folder.url.appendingPathComponent("pdf-sort-log.jsonl")
        let validLine = try Data(contentsOf: logURL)

        var bytes = validLine
        for line in ["not json", "{}", "[1,2]", "{\"operation_id\":7}"] {
            bytes.append(Data((line + "\n").utf8))
        }
        bytes.append(Data(repeating: UInt8(ascii: "a"), count: 10 * 1024 * 1024))
        bytes.append(UInt8(ascii: "\n"))
        var generator = SeededGenerator(seed: 2026)
        for _ in 0..<200 {
            let count = Int.random(in: 1...300, using: &generator)
            let line = (0..<count).map { _ in UInt8.random(in: 0...255, using: &generator) }.map { $0 == 10 ? 11 : $0 }
            bytes.append(contentsOf: line)
            bytes.append(UInt8(ascii: "\n"))
        }
        bytes.append(validLine)
        bytes.append(Data("{\"operation_id\":\"6F96".utf8))
        try bytes.write(to: logURL)

        let read = try FilingLog.read(ingestFolder: folder.url)
        #expect(read.records == [Self.intent, Self.intent])
        #expect(read.skippedLines == 205)
        #expect(try FilingLog.read(ingestFolder: folder.appendingFolder("Empty")) == LogReadResult(records: [], skippedLines: 0))
    }

    // One writer at a time. The log never follows a link, and a new log file is readable only by the user.
    @Test func oneWriterAtATimeAndNoLinkFollowing() throws {
        let folder = try LogTestFolder()
        defer { folder.remove() }

        let first = try FilingLog(ingestFolder: folder.url)
        #expect(throws: FilingLogError.logBusy) { try FilingLog(ingestFolder: folder.url) }
        first.close()
        first.close()
        let second = try FilingLog(ingestFolder: folder.url)
        second.close()
        let attributes = try FileManager.default.attributesOfItem(atPath: second.fileURL.path)
        #expect((attributes[.posixPermissions] as? NSNumber)?.intValue == 0o600)

        let linked = folder.appendingFolder("Linked")
        try FileManager.default.createDirectory(at: linked, withIntermediateDirectories: true)
        let target = linked.appendingPathComponent("target.txt")
        try Data("keep".utf8).write(to: target)
        try FileManager.default.createSymbolicLink(
            at: linked.appendingPathComponent("pdf-sort-log.jsonl"), withDestinationURL: target)
        #expect(throws: FilingLogError.cannotOpen(errno: ELOOP)) { try FilingLog(ingestFolder: linked) }
        #expect(throws: FilingLogError.cannotOpen(errno: ELOOP)) { try FilingLog.read(ingestFolder: linked) }
        #expect(try String(contentsOf: target, encoding: .utf8) == "keep")

        let withFolder = folder.appendingFolder("WithFolder")
        try FileManager.default.createDirectory(
            at: withFolder.appendingPathComponent("pdf-sort-log.jsonl"), withIntermediateDirectories: true)
        do {
            _ = try FilingLog(ingestFolder: withFolder)
            Issue.record("A folder named pdf-sort-log.jsonl opened as a log")
        } catch let error as FilingLogError {
            guard case .cannotOpen = error else {
                Issue.record("Expected cannotOpen, got \(error)")
                return
            }
        }
    }

    // Rule: each digit run of 6 or more digits, and each money amount, becomes [removed]. Shorter runs and dates stay.
    @Test func reasonsLoseDigitRunsAndAmounts() throws {
        #expect(
            LogRedaction.redact("Statement for account 12345678 with balance $1,250.00.")
                == "Statement for account [removed] with balance [removed].")

        for length in 1...12 {
            for separator in ["", " ", "-"] {
                let digits = (0..<length).map { String(($0 + 1) % 10) }.joined(separator: separator)
                let expected = length >= 6 ? "id [removed] end" : "id \(digits) end"
                #expect(LogRedaction.redact("id \(digits) end") == expected, "\(length) digits, separator '\(separator)'")
            }
        }

        let amounts = [
            "$1,204.55", "$5", "\u{20AC}30", "\u{00A3}5.00", "\u{00A5}1200", "1204.55 USD", "USD 1204.55", "30 EUR", "12.50 GBP",
            "5,000.00 SEK", "BRL 900.00",
        ]
        for amount in amounts {
            #expect(LogRedaction.redact("paid \(amount) today") == "paid [removed] today", "\(amount)")
        }
        for kept in ["Closing date 2026-12-20.", "12 PDF pages", "page 3 of 4", "Invoice 2021-03-31 from Citizens Bank"] {
            #expect(LogRedaction.redact(kept) == kept)
        }

        let folder = try LogTestFolder()
        defer { folder.remove() }
        var record = Self.result
        record.reason = "Acct 1234 5678 9012 owes $1,204.55."
        let log = try FilingLog(ingestFolder: folder.url, timeZone: Self.utc)
        try log.append(record)
        log.close()
        let text = try String(contentsOf: log.fileURL, encoding: .utf8)
        #expect(text.contains("\"reason\":\"Acct [removed] owes [removed].\""))
        #expect(!text.contains("9012"))
        #expect(!text.contains("1,204"))

        let longFolder = folder.appendingFolder("Long")
        try FileManager.default.createDirectory(at: longFolder, withIntermediateDirectories: true)
        var long = Self.result
        long.reason = String(repeating: "word ", count: 1000)
        let longLog = try FilingLog(ingestFolder: longFolder, timeZone: Self.utc)
        try longLog.append(long)
        longLog.close()
        #expect(try FilingLog.read(ingestFolder: longFolder).records.first?.reason?.count == 1000)
    }
}

/// A new temporary folder for one test.
struct LogTestFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory.appendingPathComponent("FilingLogTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func appendingFolder(_ name: String) -> URL {
        url.appendingPathComponent(name)
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }
}

/// A random number generator that gives the same values for the same seed (SplitMix64).
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}
