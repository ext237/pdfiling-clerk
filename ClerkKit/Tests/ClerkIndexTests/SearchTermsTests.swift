// needs: swift
// run: swift test --package-path ClerkKit --filter SearchTermsTests
//
// Acceptance tests of CLERK-010-T01. Protected: the developer does not change this file.
// Covers CLERK-010-R02.

import ClerkIndex
import Testing

@Suite struct SearchTermsTests {

    @Test func wordsAndQuotedPhrasesAreTerms() {
        #expect(SearchTerms.parse(#"Citizens "bank statement" 2021"#) == ["citizens", "bank statement", "2021"])
        #expect(SearchTerms.parse("  Gas   Co  ") == ["gas", "co"])
        #expect(SearchTerms.parse(#"  "" "  " "#) == [])
        #expect(SearchTerms.parse("") == [])
        #expect(SearchTerms.parse(#""Open phrase"#) == ["open phrase"])
        #expect(SearchTerms.parse("Café Crème") == ["cafe", "creme"])
    }

    @Test func foldingIgnoresCaseAndAccents() {
        #expect(SearchTerms.fold("Café CRÈME Ñandú") == "cafe creme nandu")
        #expect(SearchTerms.fold("INV-0042") == "inv-0042")
    }

    @Test func aTermBecomesAnFtsPrefixPhrase() {
        #expect(SearchTerms.ftsPhrase("bank statement") == #""bank statement"*"#)
        #expect(SearchTerms.ftsPhrase(#"say "hi""#) == #""say ""hi"""*"#)
    }
}
