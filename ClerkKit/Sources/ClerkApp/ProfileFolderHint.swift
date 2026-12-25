import ClerkStorage

extension ClerkStorage.ProfileFolder {
    /// One line under the folder's title in Settings that says what the folder is for.
    var hint: String {
        switch self {
        case .ingestFolder: "Put new PDFs here. PDFiling Clerk sorts each PDF that arrives in this folder."
        case .archiveRoot: "Your filing folders live here. Each sorted PDF is moved into one of them."
        }
    }
}
