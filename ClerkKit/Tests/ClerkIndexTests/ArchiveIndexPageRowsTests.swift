// The page text rows are numbered by PDF, and an older index is upgraded once.

@testable import ClerkIndex
import ClerkModel
import Foundation
import Testing

@Suite struct ArchiveIndexPageRowsTests {

    @Test func anOlderIndexKeepsItsPageTextAfterTheUpgrade() throws {
        let folder = try IndexTestFolder()
        defer { folder.remove() }
        let url = folder.url.appendingPathComponent(ArchiveIndex.fileName)
        let profile = UUID()
        do {
            let index = try ArchiveIndex(url: url)
            for path in ["Banks/a.pdf", "Banks/b.pdf"] {
                try index.upsert(IndexEntry(
                    profileID: profile, archivePath: path, byteSize: 1, modifiedAt: 0, currentFingerprint: path,
                    pageCount: 2, keywords: [], filingData: nil))
            }
            // Make the rows as an older index had them: any row number, and version 0.
            try index.database.execute("""
                DELETE FROM page_text;
                INSERT INTO page_text (text, entry_id, page) VALUES ('second page of b', 2, 2);
                INSERT INTO page_text (text, entry_id, page) VALUES ('first page of a', 1, 1);
                INSERT INTO page_text (text, entry_id, page) VALUES ('first page of b', 2, 1);
                PRAGMA user_version = 0;
                """)
        }

        let index = try ArchiveIndex(url: url)

        #expect(try index.pageTexts(profileID: profile, path: "Banks/b.pdf") == ["first page of b", "second page of b"])
        #expect(try index.pageTexts(profileID: profile, path: "Banks/a.pdf") == ["first page of a"])
        let hits = try index.search(SearchQuery(text: "second"))
        #expect(hits.map(\.entry.archivePath) == ["Banks/b.pdf"])
        #expect(hits.first?.pages.map(\.page) == [2])
        try index.remove(profileID: profile, path: "Banks/b.pdf")
        #expect(try index.database.query("SELECT count(*) FROM page_text") == [[.integer(1)]])
    }
}
