import Foundation

/// How the app classifies a document.
public enum ClassificationMode: String, Codable, Equatable, Sendable {
    /// A local model on this Mac.
    case offline = "offline"
    /// A hosted model service.
    case online = "online"
    /// Learned rules only. No model.
    case localRules = "local_rules"
}

/// Where a filing category came from.
public enum CategorySource: String, Codable, Equatable, Sendable {
    /// One of the starter categories.
    case starter
    /// The user added it.
    case user
    /// A model suggested it.
    case model
    /// The app found the folder in the archive.
    case found
}

/// The text extraction settings of a profile.
public struct TextSettings: Codable, Equatable, Sendable {
    /// The most pages that OCR reads in one PDF.
    public var ocrPageLimit: Int
    /// The number of first pages in the text sample.
    public var firstPages: Int
    /// The readable characters that make the first pages workable.
    public var readableThreshold: Int

    /// The default settings: 25 OCR pages, 3 first pages, and 120 readable characters.
    public static let defaults = TextSettings(ocrPageLimit: 25, firstPages: 3, readableThreshold: 120)

    /// Makes text settings.
    public init(ocrPageLimit: Int, firstPages: Int, readableThreshold: Int) {
        self.ocrPageLimit = ocrPageLimit
        self.firstPages = firstPages
        self.readableThreshold = readableThreshold
    }

    private enum CodingKeys: String, CodingKey {
        case ocrPageLimit = "ocr_page_limit"
        case firstPages = "first_pages"
        case readableThreshold = "readable_threshold"
    }
}

/// A filing category of one profile. The name is not `Category`:
/// the `ObjectiveC` module, which Foundation imports, has a type with that name.
public struct FilingCategory: Codable, Equatable, Sendable {
    /// The unique ID of the category.
    public var id: UUID
    /// The ID of the profile that owns the category.
    public var profileID: UUID
    /// The name of the category, which is also its folder name.
    public var name: String
    /// Whether the category is on.
    public var checked: Bool
    /// Whether the user removed the category.
    public var removed: Bool
    /// Where the category came from.
    public var source: CategorySource

    /// The 20 starter categories, in order.
    public static let starterCategoryNames: [String] = [
        "Banks",
        "Checks",
        "Credit Cards",
        "Loans",
        "Taxes",
        "Investments and Retirement",
        "Insurance",
        "Housing",
        "Electricity",
        "Gas",
        "Water",
        "Internet and Phone",
        "Medical and Dental",
        "Vehicles",
        "Employment and Benefits",
        "Education",
        "Donations",
        "Travel",
        "Receipts and Warranties",
        "Legal and Personal Records",
    ]

    /// Makes a filing category.
    public init(
        id: UUID,
        profileID: UUID,
        name: String,
        checked: Bool,
        removed: Bool,
        source: CategorySource
    ) {
        self.id = id
        self.profileID = profileID
        self.name = name
        self.checked = checked
        self.removed = removed
        self.source = source
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case profileID = "profile_id"
        case name
        case checked
        case removed
        case source
    }
}

/// The settings that a profile owns.
public struct ProfileSettings: Codable, Equatable, Sendable {
    /// The text extraction settings.
    public var text: TextSettings
    /// How the app classifies a document.
    public var mode: ClassificationMode
    /// The address of the Ollama server.
    public var ollamaAddress: String
    /// The name of the selected Ollama model, or nil before the user selects one.
    public var ollamaModel: String?
    /// Whether the background check watches the ingest folder.
    public var watchInBackground: Bool
    /// The filing categories of the profile.
    public var categories: [FilingCategory]
    /// True after the app made the starter folders of the archive root, or found that it had its own. CLERK-007-R31.
    public var foldersMade: Bool?
    /// False when filed PDFs keep their filenames. Nil, in settings saved before this setting, means true. CLERK-004-R38.
    public var renameFiles: Bool?
    /// The compression settings. Nil, in settings saved before CLERK-014, means the defaults.
    public var compression: CompressionSettings?
    /// The Convert to PDF settings. Nil, in settings saved before CLERK-015, means nothing is converted.
    public var conversion: ConversionSettings?

    /// The Convert to PDF settings, or their defaults. CLERK-015-R01.
    public var conversionSettings: ConversionSettings {
        conversion ?? .off
    }

    /// The compression settings, or their defaults. CLERK-014-R01.
    public var compressionSettings: CompressionSettings {
        compression ?? .defaults
    }

    /// True when filed PDFs get a new filename from their date, issuer and type. CLERK-004-R38.
    public var renamesFiles: Bool {
        renameFiles ?? true
    }

    /// Makes profile settings.
    public init(
        text: TextSettings,
        mode: ClassificationMode,
        ollamaAddress: String,
        watchInBackground: Bool,
        categories: [FilingCategory],
        ollamaModel: String? = nil
    ) {
        self.text = text
        self.mode = mode
        self.ollamaAddress = ollamaAddress
        self.ollamaModel = ollamaModel
        self.watchInBackground = watchInBackground
        self.categories = categories
    }

    /// The defaults of a new profile, with the starter categories.
    public static func defaults(profileID: UUID) -> ProfileSettings {
        let categories = FilingCategory.starterCategoryNames.map { name in
            FilingCategory(
                id: UUID(),
                profileID: profileID,
                name: name,
                checked: true,
                removed: false,
                source: .starter
            )
        }
        return ProfileSettings(
            text: .defaults,
            mode: .offline,
            ollamaAddress: defaultOllamaAddress,
            watchInBackground: false,
            categories: categories
        )
    }

    /// The Ollama address of a new profile.
    public static let defaultOllamaAddress = "http://localhost:11434"

    private enum CodingKeys: String, CodingKey {
        case text
        case mode
        case ollamaAddress = "ollama_address"
        case ollamaModel = "ollama_model"
        case watchInBackground = "watch_in_background"
        case categories
        case foldersMade = "folders_made"
        case renameFiles = "rename_files"
        case compression
        case conversion
    }
}
