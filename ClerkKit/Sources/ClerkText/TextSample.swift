/// Chooses the pages of the text sample. It reads no PDF.
/// CLERK-002-R12, CLERK-002-R13, CLERK-002-R17, CLERK-002-R18.
public enum TextSample {

    /// The allowed values of the `first_pages` setting.
    public static let firstPagesRange: ClosedRange<Int> = 1...10

    /// The number of last pages in the fallback sample.
    public static let fallbackLastPages = 6

    /// Returns the page numbers of the sample, in order, each one time.
    /// Page numbers start at 1. The last page is `count`.
    public static func pages(count: Int, firstPages: Int, workable: Bool) -> [Int] {

        // A PDF with no pages has no sample.
        guard count > 0 else {
            return []
        }

        // Clamp the setting to its allowed range.
        let firstCount = min(max(firstPages, firstPagesRange.lowerBound), firstPagesRange.upperBound)

        // A short PDF gives all pages, also when the first pages are not workable.
        if count <= firstCount + 1 {
            return Array(1...count)
        }

        // Workable first pages: the first pages and the last page.
        if workable {
            return Array(1...firstCount) + [count]
        }

        // Not workable: the first pages and the last 6 pages. The ranges can overlap.
        let lastStart = max(1, count - (fallbackLastPages - 1))
        return Array(Set(Array(1...firstCount) + Array(lastStart...count))).sorted()
    }
}
