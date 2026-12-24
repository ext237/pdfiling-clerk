// Covers the Title Case of new folder names from the model.

import ClerkModel
import Testing

@Suite struct CategoryNameTitleCaseTests {

    @Test func eachWordStartsWithACapitalExceptJoiningWordsInside() {
        #expect(CategoryName.titleCased("bank statements") == "Bank Statements")
        #expect(CategoryName.titleCased("investments and retirement") == "Investments and Retirement")
        #expect(CategoryName.titleCased("the art of travel") == "The Art of Travel")
        #expect(CategoryName.titleCased("pets") == "Pets")
    }

    @Test func wordsWithACapitalStayAsTheyAre() {
        #expect(CategoryName.titleCased("IRS letters") == "IRS Letters")
        #expect(CategoryName.titleCased("Home Repairs") == "Home Repairs")
        #expect(CategoryName.titleCased("eBay sales") == "eBay Sales")
    }
}
