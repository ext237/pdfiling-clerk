import ClerkIndex
import ClerkModel
import ClerkStorage
import Foundation
import Observation

/// The state of Settings > Sorting Rules. CLERK-008-R09 to R13, R20, R22.
@MainActor
@Observable
public final class SortingRulesModel {
    /// All saved rules.
    public private(set) var rules: [SortingRule] = []
    /// The saved profiles, for the folder and profile names.
    public private(set) var profiles: [Profile] = []
    /// The search text.
    public var search = ""
    /// The message of the last action that failed, or nil.
    public var message: String?

    private let containerURL: URL
    private var store: RuleStore?

    /// Makes the model for the rules in `containerURL`.
    public init(containerURL: URL) {
        self.containerURL = containerURL
    }

    /// The rules that match the search by issuer, document type, folder or match term. CLERK-008-R10.
    public var visible: [SortingRule] {
        let words = SearchTerms.fold(search).split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return rules }
        return rules.filter { rule in
            let fields = [rule.issuer, rule.documentType, folderName(rule) ?? ""] + rule.matchTerms
            let text = SearchTerms.fold(fields.joined(separator: " "))
            return words.allSatisfy(text.contains)
        }
    }

    /// True when the rules of more than one profile can be shown.
    public var showsProfiles: Bool { Set(rules.map(\.profileID)).count > 1 }

    /// Reads the rules and the profiles again. A rule whose folder is gone is suspended.
    public func reload() {
        profiles = (try? SettingsReader(containerURL: containerURL).profiles()) ?? []
        do {
            let opened = try store ?? RuleStore(url: containerURL.appendingPathComponent(RuleStore.fileName))
            store = opened
            var loaded = try opened.rules(profileID: nil)
            for rule in loaded where rule.state != .suspended && folderName(rule) == nil {
                try opened.suspendRules(categoryID: rule.categoryID)
            }
            if loaded.contains(where: { $0.state != .suspended && folderName($0) == nil }) {
                loaded = try opened.rules(profileID: nil)
            }
            rules = loaded
        } catch {
            message = "The sorting rules cannot be read."
        }
    }

    /// The current name of the rule's folder, or nil when the folder was removed. CLERK-008-R20.
    public func folderName(_ rule: SortingRule) -> String? {
        owner(of: rule)?.ownSettings.categories.first { $0.id == rule.categoryID && !$0.removed }?.name
    }

    /// The name of the rule's profile.
    public func profileName(_ rule: SortingRule) -> String {
        owner(of: rule)?.name ?? "Removed profile"
    }

    /// The checked folders that a suspended rule can be given. CLERK-008-R22.
    public func folderChoices(_ rule: SortingRule) -> [FilingCategory] {
        owner(of: rule)?.ownSettings.categories.filter { $0.checked && !$0.removed } ?? []
    }

    /// How the rule finds the date, in words.
    public static func dateText(_ method: DateMethod) -> String {
        let place = method.label.map { "After “\($0)”" } ?? "First date"
        switch method.precision {
        case .day: return place
        case .month: return place + " (month)"
        case .year: return place + " (year)"
        case .none: return "None"
        }
    }

    /// Turns a rule on or off. CLERK-008-R11.
    public func setOn(_ rule: SortingRule, _ on: Bool) {
        change { try $0.setState(on ? .active : .off, id: rule.id) }
    }

    /// Deletes a rule. The view asked for confirmation first. CLERK-008-R12.
    public func delete(_ rule: SortingRule) {
        change { try $0.delete(id: rule.id) }
    }

    /// Gives a suspended rule a folder, and makes it active. CLERK-008-R22.
    public func assign(_ rule: SortingRule, to category: FilingCategory) {
        change { try $0.assignCategory(category.id, id: rule.id, now: Date()) }
    }

    private func change(_ action: (RuleStore) throws -> Void) {
        guard let store else { return }
        do {
            try action(store)
        } catch {
            message = "The sorting rule cannot be changed."
        }
        reload()
    }

    /// The profile whose folders the rule uses.
    private func owner(of rule: SortingRule) -> Profile? {
        profiles.first { $0.profileID == rule.profileID }
    }
}
