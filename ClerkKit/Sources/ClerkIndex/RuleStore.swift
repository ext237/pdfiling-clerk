import ClerkModel
import Foundation

/// The sorting rules in `rules.sqlite` in the App Group container. CLERK-008-R06, R07, R08, R14, R16, R19.
public final class RuleStore: @unchecked Sendable {
    /// The file name of the database in the container.
    public static let fileName = "rules.sqlite"

    /// The connection.
    let database: SQLiteDatabase

    /// `issuer_key` and `type_key` are `SearchTerms.fold` of the issuer and the type; `terms` is a JSON array.
    private static let schema = """
        CREATE TABLE IF NOT EXISTS rules (
            id TEXT PRIMARY KEY,
            profile_id TEXT NOT NULL,
            issuer TEXT NOT NULL,
            document_type TEXT NOT NULL,
            issuer_key TEXT NOT NULL,
            type_key TEXT NOT NULL,
            terms TEXT NOT NULL,
            category_id TEXT NOT NULL,
            date_label TEXT,
            date_precision TEXT NOT NULL,
            state TEXT NOT NULL,
            filed_count INTEGER NOT NULL,
            updated_at REAL NOT NULL,
            UNIQUE (profile_id, issuer_key, type_key)
        );
        CREATE INDEX IF NOT EXISTS rules_profile_state ON rules (profile_id, state);
        CREATE INDEX IF NOT EXISTS rules_category ON rules (category_id);
        """

    /// Opens the rules at `url`. A missing file is made; a damaged file is made new.
    public init(url: URL) throws {
        func open(_ url: URL) throws -> SQLiteDatabase {
            let database = try SQLiteDatabase(url: url)
            let rows = try database.query("PRAGMA quick_check")
            if rows.isEmpty || rows[0] != [.text("ok")] {
                throw SQLiteError(code: 11, message: "The rules are damaged.")
            }
            try database.execute(Self.schema)
            return database
        }
        do {
            database = try open(url)
        } catch let error as SQLiteError where error.meansDamaged {
            for suffix in ["", "-wal", "-shm", "-journal"] {
                try? FileManager.default.removeItem(atPath: url.path + suffix)
            }
            database = try open(url)
        }
    }

    /// Saves a learned rule. A saved rule with the same profile, issuer and type (folded) is updated:
    /// its issuer, type, terms, folder, date method and time change; its ID, state and count stay. CLERK-008-R06, R07.
    public func save(_ rule: SortingRule) throws {
    }

    /// All rules, or the rules of one profile, sorted by issuer, then type.
    public func rules(profileID: UUID?) throws -> [SortingRule] {
        []
    }

    /// The active rules of a profile. CLERK-008-R14, R16.
    public func activeRules(profileID: UUID) throws -> [SortingRule] {
        []
    }

    /// The rule with this ID, or nil.
    public func rule(id: UUID) throws -> SortingRule? {
        nil
    }

    /// Turns a rule on or off. CLERK-008-R11.
    public func setState(_ state: RuleState, id: UUID) throws {
    }

    /// Deletes a rule. A later filing can learn it again. CLERK-008-R06.
    public func delete(id: UUID) throws {
    }

    /// Adds one to the count of PDFs that the rule filed. Nothing else changes. CLERK-008-R19.
    public func recordFiling(id: UUID) throws {
    }

    /// Gives a rule a new folder and makes it active. CLERK-008-R22.
    public func assignCategory(_ categoryID: UUID, id: UUID, now: Date) throws {
    }

    /// Suspends each rule of a removed folder. CLERK-008 states.
    public func suspendRules(categoryID: UUID) throws {
    }
}
