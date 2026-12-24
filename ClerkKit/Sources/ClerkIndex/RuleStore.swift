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
        let encoder = JSONEncoder()
        let termsData = try encoder.encode(rule.matchTerms)
        let termsText = String(decoding: termsData, as: UTF8.self)

        let dateLabel = rule.dateMethod.label.map { SQLiteValue.text($0) } ?? .null
        let datePrecision = SQLiteValue.text(rule.dateMethod.precision.rawValue)
        let state = SQLiteValue.text(rule.state.rawValue)
        let filedCount = SQLiteValue.integer(Int64(rule.filedCount))
        let updatedAt = SQLiteValue.real(rule.updatedAt)

        let issuerKey = Self.key(rule.issuer)
        let typeKey = Self.key(rule.documentType)

        try database.run(
            """
            INSERT INTO rules (id, profile_id, issuer, document_type, issuer_key, type_key, terms, category_id,
                               date_label, date_precision, state, filed_count, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT (profile_id, issuer_key, type_key) DO UPDATE SET
                issuer = excluded.issuer, document_type = excluded.document_type, terms = excluded.terms,
                category_id = excluded.category_id, date_label = excluded.date_label,
                date_precision = excluded.date_precision, updated_at = excluded.updated_at,
                state = CASE WHEN rules.state = 'suspended' THEN 'active' ELSE rules.state END
            """,
            [
                .text(rule.id.uuidString),
                .text(rule.profileID.uuidString),
                .text(rule.issuer),
                .text(rule.documentType),
                .text(issuerKey),
                .text(typeKey),
                .text(termsText),
                .text(rule.categoryID.uuidString),
                dateLabel,
                datePrecision,
                state,
                filedCount,
                updatedAt
            ]
        )
    }

    /// Replaces every rule with `rules`, in one transaction: a settings restore. CLERK-012.
    public func replaceAll(_ rules: [SortingRule]) throws {
        try database.transaction {
            try database.run("DELETE FROM rules")
            for rule in rules {
                try save(rule)
            }
        }
    }

    /// All rules, or the rules of one profile, sorted by issuer, then type.
    public func rules(profileID: UUID?) throws -> [SortingRule] {
        let condition: String
        let values: [SQLiteValue]

        if let profileID {
            condition = " WHERE profile_id = ?"
            values = [.text(profileID.uuidString)]
        } else {
            condition = ""
            values = []
        }

        return try select("\(condition) ORDER BY issuer_key, type_key", values)
    }

    /// The active rules of a profile. CLERK-008-R14, R16.
    public func activeRules(profileID: UUID) throws -> [SortingRule] {
        let condition = " WHERE profile_id = ? AND state = 'active' ORDER BY issuer_key, type_key"
        let values: [SQLiteValue] = [.text(profileID.uuidString)]
        return try select(condition, values)
    }

    /// The rule with this ID, or nil.
    public func rule(id: UUID) throws -> SortingRule? {
        let condition = " WHERE id = ?"
        let values: [SQLiteValue] = [.text(id.uuidString)]
        let rows = try select(condition, values)
        return rows.first
    }

    /// Turns a rule on or off. CLERK-008-R11.
    public func setState(_ state: RuleState, id: UUID) throws {
        try database.run("UPDATE rules SET state = ? WHERE id = ?", [.text(state.rawValue), .text(id.uuidString)])
    }

    /// Deletes a rule. A later filing can learn it again. CLERK-008-R06.
    public func delete(id: UUID) throws {
        try database.run("DELETE FROM rules WHERE id = ?", [.text(id.uuidString)])
    }

    /// Adds one to the count of PDFs that the rule filed. Nothing else changes. CLERK-008-R19.
    public func recordFiling(id: UUID) throws {
        try database.run("UPDATE rules SET filed_count = filed_count + 1 WHERE id = ?", [.text(id.uuidString)])
    }

    /// Gives a rule a new folder and makes it active. CLERK-008-R22.
    public func assignCategory(_ categoryID: UUID, id: UUID, now: Date) throws {
        try database.run(
            "UPDATE rules SET category_id = ?, state = 'active', updated_at = ? WHERE id = ?",
            [.text(categoryID.uuidString), .real(now.timeIntervalSince1970), .text(id.uuidString)]
        )
    }

    /// Suspends each rule of a removed folder. CLERK-008 states.
    public func suspendRules(categoryID: UUID) throws {
        try database.run("UPDATE rules SET state = 'suspended' WHERE category_id = ?", [.text(categoryID.uuidString)])
    }

    // MARK: - Private

    /// The key for a text value.
    private static func key(_ text: String) -> String {
        return SearchTerms.fold(text).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// Selects rules from the database.
    private func select(_ condition: String, _ values: [SQLiteValue]) throws -> [SortingRule] {
        let sql = """
            SELECT id, profile_id, issuer, document_type, terms, category_id, date_label, date_precision, state, filed_count, updated_at
            FROM rules\(condition)
            """

        let rows = try database.query(sql, values)
        var result: [SortingRule] = []

        for row in rows {
            guard
                case let .text(idString) = row[0],
                case let .text(profileIDString) = row[1],
                case let .text(issuer) = row[2],
                case let .text(documentType) = row[3],
                case let .text(termsText) = row[4],
                case let .text(categoryIDString) = row[5],
                case let .text(datePrecisionString) = row[7],
                case let .text(stateString) = row[8],
                case let .integer(filedCount) = row[9],
                case let .real(updatedAt) = row[10]
            else {
                // Skip invalid rows
                continue
            }

            guard
                let id = UUID(uuidString: idString),
                let profileID = UUID(uuidString: profileIDString),
                let categoryID = UUID(uuidString: categoryIDString)
            else {
                // Skip invalid UUIDs
                continue
            }

            let decoder = JSONDecoder()
            guard let termsData = termsText.data(using: .utf8),
                  let matchTerms = try? decoder.decode([String].self, from: termsData)
            else {
                // Skip invalid terms
                continue
            }

            let dateLabel: String?
            switch row[6] {
            case .text(let label):
                dateLabel = label
            default:
                dateLabel = nil
            }

            let precision = DatePrecision(rawValue: datePrecisionString) ?? .day
            let state = RuleState(rawValue: stateString) ?? .active

            let dateMethod = DateMethod(label: dateLabel, precision: precision)

            let rule = SortingRule(
                id: id,
                profileID: profileID,
                issuer: issuer,
                documentType: documentType,
                matchTerms: matchTerms,
                categoryID: categoryID,
                dateMethod: dateMethod,
                state: state,
                filedCount: Int(filedCount),
                updatedAt: updatedAt
            )

            result.append(rule)
        }

        return result
    }
}
