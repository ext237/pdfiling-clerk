import ClerkClassify
import ClerkEngine
import ClerkIndex
import ClerkModel
import ClerkText
import Foundation
import Testing

@Suite struct FilingPipelineRulesTests {
    private static let answer = """
        {"document_date":"2021-03-31","date_precision":"day","date_evidence":"March 31, 2021",
        "entity":"Citizens Bank","document_type":"Statement","filing_reason":"A monthly bank statement.",
        "category":"Banks","tags":[]}
        """

    private struct Setup {
        let folder: EngineTestFolder
        let ingest: URL
        let archive: URL
        let log: FilingLog
        let rules: RuleStore
        let profileID = UUID()
        let banks: FilingCategory

        init() throws {
            folder = try EngineTestFolder()
            ingest = folder.url.appendingPathComponent("In")
            archive = folder.url.appendingPathComponent("Archive")
            try FileManager.default.createDirectory(at: ingest, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: archive.appendingPathComponent("Banks"), withIntermediateDirectories: true)
            log = try FilingLog(ingestFolder: ingest)
            rules = try RuleStore(url: folder.url.appendingPathComponent(RuleStore.fileName))
            banks = FilingCategory(id: UUID(), profileID: profileID, name: "Banks", checked: true, removed: false, source: .starter)
        }

        func profile(_ mode: ClassificationMode) -> PipelineProfile {
            PipelineProfile(
                ingestFolder: ingest, archiveRoot: archive, categories: [banks], otherProfileFolders: [],
                ocrPageLimit: 25, firstPages: 3, mode: mode, ruleOwnerID: profileID)
        }

        /// A model that answers, or one that fails the test when it is asked.
        func pipeline(modelAnswers: Bool) -> FilingPipeline {
            let model = modelAnswers
                ? FixedModel(text: FilingPipelineRulesTests.answer, error: nil)
                : FixedModel(text: "", error: .notRunning(address: "model must not be asked"))
            return FilingPipeline(
                preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
                classifier: Classifier(client: model), log: log, timeZone: TimeZone(identifier: "UTC") ?? .current,
                profileID: profileID, rules: rules)
        }

        func scan(_ name: String) throws -> URL {
            let url = ingest.appendingPathComponent(name)
            try EngineTestPdf.write(to: url, pages: 1)
            return url
        }

        func remove() {
            log.close()
            folder.remove()
        }
    }

    @Test func aModelFilingTeachesARule() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        _ = try await setup.pipeline(modelAnswers: true).process(try setup.scan("a.pdf"), profile: setup.profile(.offline))
        let saved = try setup.rules.rules(profileID: setup.profileID)
        #expect(saved.map(\.issuer) == ["Citizens Bank"])
        #expect(saved.first?.categoryID == setup.banks.id)
        #expect(saved.first?.matchTerms == ["Citizens Bank", "Statement"])
    }

    @Test func filedByNamesTheModelOrTheRule() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let byModel = try await setup.pipeline(modelAnswers: true).process(
            try setup.scan("a.pdf"), profile: setup.profile(.offline))
        let byRule = try await setup.pipeline(modelAnswers: false).process(
            try setup.scan("b.pdf"), profile: setup.profile(.localRules))
        let noRule = try await setup.pipeline(modelAnswers: false).process(
            try setup.scan("c.pdf"), profile: PipelineProfile(
                ingestFolder: setup.ingest, archiveRoot: setup.archive, categories: [setup.banks],
                otherProfileFolders: [], ocrPageLimit: 25, firstPages: 3, mode: .localRules, ruleOwnerID: UUID()))

        #expect(byModel.filedBy == "mock/model")
        #expect(byRule.filedBy == "Rule: Citizens Bank Statement")
        #expect(noRule.filedBy == "Learned rules")
    }

    /// With no rules store, Local Rules mode keeps the PDF in place instead of sending it to review.
    @Test func unreadableRulesKeepThePdfInPlace() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let pipeline = FilingPipeline(
            preparation: TextPreparation(triage: PageTriage(recognizer: FixedRecognizer())),
            classifier: Classifier(client: FixedModel(text: "", error: nil)), log: setup.log, profileID: setup.profileID)
        let pdf = try setup.scan("d.pdf")

        await #expect(throws: StagedMoveError.self) {
            _ = try await pipeline.process(pdf, profile: setup.profile(.localRules))
        }
        #expect(FileManager.default.fileExists(atPath: pdf.path))
    }

    @Test func localRulesFileWithTheRuleAndNoModel() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        _ = try await setup.pipeline(modelAnswers: true).process(try setup.scan("a.pdf"), profile: setup.profile(.offline))
        let result = try await setup.pipeline(modelAnswers: false).process(
            try setup.scan("b.pdf"), profile: setup.profile(.localRules))
        #expect(result.decision.outcome == .filed)
        #expect(result.destination.deletingLastPathComponent().lastPathComponent == "Banks")
        #expect(result.destination.lastPathComponent.hasPrefix("2021-03-31"))
        let saved = try setup.rules.rules(profileID: setup.profileID)
        #expect(saved.count == 1)
        #expect(saved.first?.filedCount == 1)
    }

    @Test func localRulesWithNoMatchGoToReview() async throws {
        let setup = try Setup()
        defer { setup.remove() }
        let result = try await setup.pipeline(modelAnswers: false).process(
            try setup.scan("c.pdf"), profile: setup.profile(.localRules))
        #expect(result.decision.outcome == .needsReview)
        #expect(result.decision.reason.contains("no_rule_match"))
        #expect(try setup.rules.rules(profileID: nil).isEmpty)
    }
}
