import ClerkModel
import ClerkText
import Foundation

/// Makes the rule that a model filing teaches, and checks it against the text of that PDF.
/// CLERK-008-R01, R02, R03, R04.
public enum RuleProposal {
    /// The rule of `result` for the owner profile `ownerID`, or nil when no safe rule can be made.
    /// `text` is the text sample that the model read. The rule keeps none of it but the match terms.
    public static func make(
        from result: ClassificationResult, text: String, categories: [FilingCategory], ownerID: UUID, now: Date
    ) -> SortingRule? {
        // Check that entity and documentType are not nil or empty
        guard let entity = result.entity, !entity.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        
        guard let documentType = result.documentType, !documentType.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        
        // Find the category
        guard let category = categories.first(where: { !$0.removed && $0.name.caseInsensitiveCompare(result.category) == .orderedSame }) else {
            return nil
        }
        
        // Build terms from entity, documentType and tags
        var terms: [String] = []
        let allTerms = [entity, documentType] + result.tags
        
        for term in allTerms {
            let trimmedTerm = term.trimmingCharacters(in: .whitespacesAndNewlines)
            
            // Skip if term is not within length requirements
            guard trimmedTerm.count >= 3 && trimmedTerm.count <= 80 else {
                continue
            }
            
            // Skip if term is not safe
            guard isSafe(trimmedTerm) else {
                continue
            }
            
            // Skip if term is not found in text
            guard text.range(of: trimmedTerm, options: [.caseInsensitive, .diacriticInsensitive]) != nil else {
                continue
            }
            
            // Skip if this term was already added (case insensitive)
            let isDuplicate = terms.contains { $0.caseInsensitiveCompare(trimmedTerm) == .orderedSame }
            guard !isDuplicate else {
                continue
            }
            
            terms.append(trimmedTerm)
            
            // Stop at 10 terms
            if terms.count >= 10 {
                break
            }
        }
        
        // Must have at least 2 terms, and first must be entity
        guard terms.count >= 2 && terms.first == entity.trimmingCharacters(in: .whitespacesAndNewlines) else {
            return nil
        }
        
        // Get the date method
        guard let method = dateMethod(of: result, text: text) else {
            return nil
        }
        
        // Return the sorting rule
        return SortingRule(
            profileID: ownerID,
            issuer: entity.trimmingCharacters(in: .whitespacesAndNewlines),
            documentType: documentType.trimmingCharacters(in: .whitespacesAndNewlines),
            matchTerms: terms,
            categoryID: category.id,
            dateMethod: method,
            updatedAt: now.timeIntervalSince1970
        )
    }

    /// False when `term` holds a date, a run of 6 or more digits, or a money amount. CLERK-008-R03.
    public static func isSafe(_ term: String) -> Bool {
        // Check if the term contains any dates
        let foundDates = TextDates.find(in: term)
        if !foundDates.isEmpty {
            return false
        }
        
        // Check for 6 or more consecutive digits (with optional spaces or dashes)
        // Look for a pattern that matches 6+ digits, possibly with spaces/dashes between them
        // The key is to find any sequence of at least 6 digits in a row (ignoring spaces/dashes)
        let digitSequencePattern = #"\d(?:[ -]?\d){5,}"#
        let digitRegex = try? NSRegularExpression(pattern: digitSequencePattern)
        
        if let match = digitRegex?.firstMatch(in: term, range: NSRange(location: 0, length: term.utf16.count)) {
            // If we found a match that covers the whole string or a significant portion, it's unsafe
            return false
        }
        
        // Check for money patterns - these are more complex to match properly
        // Pattern 1: currency symbol followed by optional space and digits
        let currencyPattern = #"[$€£]\s?\d"#
        let currencyRegex = try? NSRegularExpression(pattern: currencyPattern)
        if let _ = currencyRegex?.firstMatch(in: term, range: NSRange(location: 0, length: term.utf16.count)) {
            return false
        }
        
        // Pattern 2: digits with commas and decimal point (like 1,234.56)
        let moneyPattern = #"\d[\d,]*\.\d{2}\b"#
        let moneyRegex = try? NSRegularExpression(pattern: moneyPattern)
        if let _ = moneyRegex?.firstMatch(in: term, range: NSRange(location: 0, length: term.utf16.count)) {
            return false
        }
        
        return true
    }

    /// The date method that finds the date of `result` in `text` again, or nil. CLERK-008-R02.
    public static func dateMethod(of result: ClassificationResult, text: String) -> DateMethod? {
        // Get the wanted date
        guard let want = result.documentDate, result.datePrecision != .none else {
            return nil
        }
        
        // Get evidence text
        let evidence = result.dateEvidence?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        // Find dates in evidence
        let foundDates = TextDates.find(in: evidence)
        
        var label: String?
        
        // Look for a date that matches the wanted date
        for foundDate in foundDates {
            let value = foundDate.value
            
            // Check if the value (cut to the length of want) equals want
            let cutValue = String(value.prefix(want.count))
            if cutValue == want {
                // Extract label from evidence text - keep only part after last newline
                let lines = evidence.components(separatedBy: .newlines)
                let lastLine = lines.last ?? ""
                
                // Get the text before the date (before the foundDate.range)
                let rangeStart = evidence.startIndex
                let rangeEnd = foundDate.range.lowerBound
                
                if rangeStart < rangeEnd {
                    let labelRange = rangeStart..<rangeEnd
                    var candidateLabel = String(evidence[labelRange])
                    
                    // Trim whitespace and specific characters
                    candidateLabel = candidateLabel.trimmingCharacters(in: .whitespacesAndNewlines)
                    let trimChars = CharacterSet(charactersIn: ":-–—,.()")
                    candidateLabel = candidateLabel.trimmingCharacters(in: trimChars)
                    
                    // Validate label
                    if !candidateLabel.isEmpty,
                       candidateLabel.count <= 40,
                       !candidateLabel.contains(where: \.isNumber) {
                        label = candidateLabel
                        break
                    }
                }
            }
        }
        
        // Try first with the label, then without
        let methodWithLabel = DateMethod(label: label, precision: result.datePrecision)
        if let foundDate = TextDates.date(using: methodWithLabel, in: text),
           foundDate == want {
            return methodWithLabel
        }
        
        let methodWithoutLabel = DateMethod(label: nil, precision: result.datePrecision)
        if let foundDate = TextDates.date(using: methodWithoutLabel, in: text),
           foundDate == want {
            return methodWithoutLabel
        }
        
        return nil
    }
}
