// needs: swift
// run: swift test --package-path ClerkKit --filter ArchiveSearchTests
//
// Acceptance tests of CLERK-010-T02. Protected: the developer does not change this file.
// Covers CLERK-010-R02, R03, R09, R10.

import ClerkIndex
import Foundation
import Testing

@Suite struct ArchiveSearchTests {

    private static let home = UUID()
    private static let work = UUID()

    private static func add(
        _ index: ArchiveIndex, _ profile: UUID, _ path: String, date: String?, entity: String? = nil,
        keywords: [String] = [], pages: [String]? = nil
    ) throws {
        let data = date.map { FilingData(entity: entity, documentDate: $0) }
        try index.upsert(IndexEntry(
            profileID: profile, archivePath: path, byteSize: 10, modifiedAt: 0, currentFingerprint: "aa",
            pageCount: pages?.count ?? 1, keywords: keywords, filingData: data))
        try index.setPageTexts(pages, profileID: profile, path: path)
    }

    private static func makeIndex(_ folder: IndexTestFolder) throws -> ArchiveIndex {
        let index = try ArchiveIndex(url: folder.url.appendingPathComponent(ArchiveIndex.fileName))
        try add(index, home, "Banks/2021-03-31 - Citizens Bank - Statement.pdf", date: "2021-03-31",
            entity: "Citizens Bank", pages: ["Monthly statement for March.", "Closing balance and fees."])
        try add(index, home, "Utilities/2021-04 - Gas Co - Bill.pdf", date: "2021-04", entity: "Gas Co",
            keywords: ["heating"], pages: ["Your gas bill. Invoice INV-0042.", "Pay by April 30."])
        try add(index, work, "Banks/2022-01-15 - Café Crème - Receipt.pdf", date: "2022-01-15",
            pages: ["Coffee receipt"])
        try add(index, home, "Taxes/scan 7.pdf", date: nil, pages: nil)
        return index
    }

    private static func names(_ hits: [SearchHit]) -> [String] {
        hits.map(\.entry.archivePath)
    }

    @Test func eachWordMustMatchInTheNameTheFilingDataTheKeywordsOrThePageText() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let index = try Self.makeIndex(folder)

        #expect(Self.names(try index.search(SearchQuery(text: "citizens closing"))) ==
            ["Banks/2021-03-31 - Citizens Bank - Statement.pdf"])
        #expect(Self.names(try index.search(SearchQuery(text: "citizens coffee"))) == [])
        #expect(Self.names(try index.search(SearchQuery(text: "HEATING"))) == ["Utilities/2021-04 - Gas Co - Bill.pdf"])
        #expect(Self.names(try index.search(SearchQuery(text: "cafe"))) ==
            ["Banks/2022-01-15 - Café Crème - Receipt.pdf"])
        #expect(Self.names(try index.search(SearchQuery(text: "scan"))) == ["Taxes/scan 7.pdf"])
        #expect(Self.names(try index.search(SearchQuery(text: #""by april""#))) ==
            ["Utilities/2021-04 - Gas Co - Bill.pdf"])
        #expect(Self.names(try index.search(SearchQuery(text: #""april by""#))) == [])
        #expect(Self.names(try index.search(SearchQuery(text: "statem"))) ==
            ["Banks/2021-03-31 - Citizens Bank - Statement.pdf"])
    }

    @Test func anEmptyQueryListsEachPdfNewestDocumentDateFirst() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let index = try Self.makeIndex(folder)

        #expect(Self.names(try index.search(SearchQuery(text: ""))) == [
            "Banks/2022-01-15 - Café Crème - Receipt.pdf", "Utilities/2021-04 - Gas Co - Bill.pdf",
            "Banks/2021-03-31 - Citizens Bank - Statement.pdf", "Taxes/scan 7.pdf",
        ])
        #expect(try index.search(SearchQuery(text: "", limit: 2)).count == 2)
    }

    @Test func theProfileAndFolderFiltersMustEachMatch() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let index = try Self.makeIndex(folder)

        #expect(Self.names(try index.search(SearchQuery(text: "", categories: ["Banks"]))) == [
            "Banks/2022-01-15 - Café Crème - Receipt.pdf", "Banks/2021-03-31 - Citizens Bank - Statement.pdf",
        ])
        #expect(Self.names(try index.search(SearchQuery(text: "", profileIDs: [Self.home], categories: ["Banks"]))) ==
            ["Banks/2021-03-31 - Citizens Bank - Statement.pdf"])
        #expect(Self.names(try index.search(SearchQuery(text: "", profileIDs: [Self.work, Self.home],
            categories: ["Banks", "Taxes"]))).count == 3)
    }

    @Test func matchingPagesAreGivenWithAnExcerpt() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let index = try Self.makeIndex(folder)

        let bill = try index.search(SearchQuery(text: "gas invoice"))
        #expect(bill.count == 1)
        #expect(bill.first?.pages.map(\.page) == [1])
        #expect(bill.first?.pages.first?.excerpt.contains("INV-0042") == true)

        let statement = try index.search(SearchQuery(text: "citizens"))
        #expect(statement.first?.pages == [])

        let long = String(repeating: "word ", count: 200) + "needle " + String(repeating: "word ", count: 200)
        try Self.add(index, Self.home, "Misc/long.pdf", date: nil, pages: [long, "needle again"])
        let hits = try index.search(SearchQuery(text: "needle"))
        #expect(hits.first?.pages.map(\.page) == [1, 2])
        #expect((hits.first?.pages.first?.excerpt.count ?? 999) <= 200)
        #expect(hits.first?.pages.first?.excerpt.contains("needle") == true)
    }
}
