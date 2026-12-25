import ClerkModel
import Foundation

/// The values of a profile that is not created yet. Settings shows them in place of a profile,
/// all empty at first. Nothing is saved until each value is set (owner, 2026-12-24).
public struct NewProfileDraft: Equatable, Sendable {
    /// The profile name.
    public var name = ""
    /// The ingest folder.
    public var ingest: URL?
    /// The archive root.
    public var archive: URL?
    /// How the profile sorts: the Ollama model or the learned rules only. Nil until chosen.
    public var mode: ClassificationMode?
    /// The Ollama model, when `mode` is the Ollama model.
    public var ollamaModel: String?

    /// Makes an empty draft.
    public init() {}

    /// The values that are still missing, in the order of the form.
    public var missing: [String] {
        var list: [String] = []
        if name.trimmingCharacters(in: .whitespaces).isEmpty { list.append("a name") }
        if ingest == nil { list.append("an ingest folder") }
        if archive == nil { list.append("an archive root") }
        if mode == nil { list.append("a Sort with choice") }
        if mode == .offline && ollamaModel == nil { list.append("a model") }
        return list
    }

    /// True when the profile can be created.
    public var isComplete: Bool { missing.isEmpty }

    /// One line that says what is missing, or nil when nothing is.
    public var missingText: String? {
        guard !missing.isEmpty else { return nil }
        return "To add the profile, choose " + ListFormatter.localizedString(byJoining: missing) + "."
    }
}
