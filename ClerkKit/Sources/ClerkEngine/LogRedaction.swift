import Foundation

/// Removes account numbers and money amounts from a log reason (CLERK-004-R32).
public enum LogRedaction {
    /// Returns `text` with each digit run of 6 or more digits, and each money amount, replaced by `[removed]`.
    public static func redact(_ text: String) -> String {
        let moneyRedacted = redactMoneyAmounts(text)
        return redactDigitRuns(moneyRedacted)
    }

    private static func redactMoneyAmounts(_ text: String) -> String {
        // Build the currency codes pattern
        let currencyCodes = Locale.commonISOCurrencyCodes.joined(separator: "|")

        // Pattern 1: Sign form - [$€£¥] ? + NUMBER
        let signPattern = "[$€£¥] ?(?:\\d{1,3}(?:,\\d{3})+|\\d+)(?:\\.\\d+)?"

        // Pattern 2: Number then code - (?<![\p{L}\d]) + NUMBER + " " + CODE + (?![\p{L}\d])
        let numberThenCodePattern = "(?<!\\p{L}\\d)(?:\\d{1,3}(?:,\\d{3})+|\\d+)(?:\\.\\d+)? (?:\(currencyCodes))(?!\\p{L}\\d)"

        // Pattern 3: Code then number - (?<![\p{L}\d]) + CODE + " " + NUMBER
        let codeThenNumberPattern = "(?<!\\p{L}\\d)(?:\(currencyCodes)) (?:\\d{1,3}(?:,\\d{3})+|\\d+)(?:\\.\\d+)?"

        // Combine all patterns with OR
        let combinedPattern = "\(signPattern)|\(numberThenCodePattern)|\(codeThenNumberPattern)"

        do {
            let regex = try NSRegularExpression(pattern: combinedPattern)
            return regex.stringByReplacingMatches(in: text, options: [], range: NSRange(location: 0, length: text.utf16.count), withTemplate: "[removed]")
        } catch {
            // Fallback to original text if regex fails
            return text
        }
    }

    private static func redactDigitRuns(_ text: String) -> String {
        // First, identify dates in the format \d{4}-\d{2}-\d{2}
        let datePattern = "(?<!\\d-)(?:\\d{4}-\\d{2}-\\d{2})(?!\\d-)"

        do {
            let regex = try NSRegularExpression(pattern: datePattern)
            let matches = regex.matches(in: text, range: NSRange(location: 0, length: text.utf16.count))

            // Split the text by dates
            var pieces: [String] = []
            var lastEnd = 0

            for match in matches {
                let range = match.range
                // Add the text before this date
                if range.location > lastEnd {
                    let start = String.Index(utf16Offset: lastEnd, in: text)
                    let end = String.Index(utf16Offset: range.location, in: text)
                    pieces.append(String(text[start..<end]))
                }
                // Add the date itself
                let dateStart = String.Index(utf16Offset: range.location, in: text)
                let dateEnd = String.Index(utf16Offset: range.location + range.length, in: text)
                pieces.append(String(text[dateStart..<dateEnd]))
                lastEnd = range.location + range.length
            }

            // Add the remaining text after the last date
            if lastEnd < text.utf16.count {
                let start = String.Index(utf16Offset: lastEnd, in: text)
                pieces.append(String(text[start...]))
            }

            // Process each piece that is not a date
            for index in pieces.indices where !isDatePiece(pieces[index]) {
                pieces[index] = redactLongDigitRunsInPiece(pieces[index])
            }

            return pieces.joined()
        } catch {
            // Fallback to original text if regex fails
            return text
        }
    }

    private static func isDatePiece(_ piece: String) -> Bool {
        let datePattern = "(?<!\\d-)(?:\\d{4}-\\d{2}-\\d{2})(?!\\d-)"
        do {
            let regex = try NSRegularExpression(pattern: datePattern)
            let matches = regex.matches(in: piece, range: NSRange(location: 0, length: piece.utf16.count))
            return !matches.isEmpty
        } catch {
            return false
        }
    }

    private static func redactLongDigitRunsInPiece(_ piece: String) -> String {
        // Pattern for digit runs of 6 or more digits with at most one space or dash between digits
        let pattern = "\\d(?:[ -]?\\d){5,}"

        do {
            let regex = try NSRegularExpression(pattern: pattern)
            return regex.stringByReplacingMatches(in: piece, options: [], range: NSRange(location: 0, length: piece.utf16.count), withTemplate: "[removed]")
        } catch {
            // Fallback to original text if regex fails
            return piece
        }
    }
}
