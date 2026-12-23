#if DEBUG
import ClerkEngine
import ClerkModel
import Foundation
import SwiftUI

// Sample data for the Xcode Canvas. Nothing here runs in the app.

/// A run that files two PDFs, keeps one in place, then stays on the next PDF.
struct PreviewRunEngine: RunEngine {
    func prepare() async -> RunPlan {
        RunPlan(waiting: 6, banner: nil)
    }

    func run(onEvent: @escaping @Sendable (RunEvent) -> Void) async -> StopCause {
        onEvent(.processing(fileName: "chase-dec.pdf", profileName: "Home"))
        onEvent(Self.moved("/Archive/Banks/2026-12-20 Chase Statement.pdf", .filed, place: .category("Banks")))
        onEvent(.newCategory("Pets", profileName: "Home"))
        onEvent(.processing(fileName: "scan-0042.pdf", profileName: "Home"))
        onEvent(Self.moved("/In/needs-review/scan-0042.pdf", .needsReview, place: .reserved("needs-review")))
        onEvent(.keptInPlace(fileName: "receipt.pdf", reason: "The PDF changed during the move."))
        onEvent(.processing(fileName: "vet-invoice.pdf", profileName: "Home"))
        try? await Task.sleep(for: .seconds(3600))
        return .finished
    }

    func requestPause() async {}

    private static func moved(_ path: String, _ outcome: FilingOutcome, place: FilingPlace) -> RunEvent {
        let decision = FilingDecision(place: place, outcome: outcome, reason: "The PDF has no readable text.")
        let result = PipelineResult(destination: URL(fileURLWithPath: path), decision: decision, newCategory: nil)
        return .moved(result, profileName: "Home")
    }
}

/// Makes an empty settings folder with sample profiles, then shows `content`.
struct SampleSettings<Content: View>: View {
    let profiles: [String]
    let content: (SettingsModel) -> Content
    @State private var model: SettingsModel?

    var body: some View {
        Group {
            if let model {
                content(model)
            } else {
                ProgressView()
            }
        }
        .task {
            let root = FileManager.default.temporaryDirectory
                .appendingPathComponent("ClerkPreview-\(UUID().uuidString)", isDirectory: true)
            let maker = SettingsModel(containerURL: root)
            for name in profiles {
                let ingest = root.appendingPathComponent("\(name)/Inbox", isDirectory: true)
                let archive = root.appendingPathComponent("\(name)/Archive", isDirectory: true)
                try? FileManager.default.createDirectory(at: ingest, withIntermediateDirectories: true)
                try? FileManager.default.createDirectory(at: archive, withIntermediateDirectories: true)
                _ = await maker.addProfile(name: name, ingest: ingest, archive: archive)
            }
            model = SettingsModel(containerURL: root) { _ in ["llama3.2:3b", "qwen3:8b"] }
        }
    }
}

#endif
