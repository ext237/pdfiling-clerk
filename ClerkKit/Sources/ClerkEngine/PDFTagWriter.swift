import ClerkIndex
import Foundation
import PDFKit

/// Writes search tags and the app data into a staged PDF. CLERK-005-R11, R12, R13, R14, R15.
public enum PDFTagWriter {

    /// The existing keywords first, then each tag that is not there yet, ignoring case. Empty tags are dropped. CLERK-005-R12.
    public static func merge(existing: [String], tags: [String]) -> [String] {
        var result = existing
        var existingSet = Set<String>()
        for keyword in existing {
            existingSet.insert(keyword.lowercased())
        }
        
        for tag in tags {
            let trimmedTag = tag.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedTag.isEmpty && !existingSet.contains(trimmedTag.lowercased()) {
                result.append(trimmedTag)
                existingSet.insert(trimmedTag.lowercased())
            }
        }
        
        return result
    }

    /// True when the PDF must not be changed: it is locked or encrypted, does not allow changes,
    /// or a page has a signature field. CLERK-005-R14.
    public static func isProtected(_ document: PDFDocument) -> Bool {
        if document.isLocked || document.isEncrypted || !document.allowsDocumentChanges {
            return true
        }
        
        // Check each page for signature fields
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else {
                continue
            }
            
            // Look through annotations on the page
            for annotation in page.annotations {
                if annotation.widgetFieldType == .signature {
                    return true
                }
            }
        }
        
        return false
    }

    /// Writes the keywords of the PDF at `url` merged with `tags`, and `appData` as JSON under `PDFFacts.appDataKey`.
    /// Returns true when the file was replaced. Returns false, and leaves the file as it was, when the PDF does not open,
    /// is protected, the write fails, or the written PDF has another page count. CLERK-005-R15.
    public static func write(tags: [String], appData: ClerkAppData, to url: URL) -> Bool {
        guard let document = PDFDocument(url: url), !isProtected(document) else { return false }
        let pages = document.pageCount
        
        // Copy existing attributes
        var attributes = document.documentAttributes ?? [:]
        
        // Merge keywords
        let oldKeywords = PDFFacts.splitKeywords(attributes[PDFDocumentAttribute.keywordsAttribute])
        let mergedKeywords = merge(existing: oldKeywords, tags: tags)
        attributes[PDFDocumentAttribute.keywordsAttribute] = mergedKeywords.joined(separator: "; ")
        
        // Add app data as JSON string
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = .withoutEscapingSlashes
            let jsonData = try encoder.encode(appData)
            let jsonString = String(data: jsonData, encoding: .utf8) ?? ""
            attributes[PDFFacts.appDataKey] = jsonString
        } catch {
            return false
        }
        
        // Apply the updated attributes
        document.documentAttributes = attributes
        
        // Create temporary file name
        let temporary = url.deletingLastPathComponent().appendingPathComponent(".clerk-tags-\(UUID().uuidString).pdf")
        
        // Write to temporary file
        if !document.write(to: temporary) {
            try? FileManager.default.removeItem(at: temporary)
            return false
        }
        
        // Verify the page count matches
        if PDFDocument(url: temporary)?.pageCount != pages {
            try? FileManager.default.removeItem(at: temporary)
            return false
        }
        
        // Replace original file with temporary file
        do {
            try FileManager.default.replaceItemAt(url, withItemAt: temporary)
        } catch {
            try? FileManager.default.removeItem(at: temporary)
            return false
        }
        
        return true
    }
}
