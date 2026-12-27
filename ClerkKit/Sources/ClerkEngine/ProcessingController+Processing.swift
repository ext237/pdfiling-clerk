import ClerkClassify
import ClerkIndex
import ClerkModel
import ClerkStorage
import Foundation

extension ProcessingController {
    /// Runs an acquired lock until the queue is empty, paused, or failed.
    func runWithLock(
        profiles: [RunProfile],
        watch: Bool,
        refreshCategories: (@Sendable (RunProfile) async -> [FilingCategory]?)?,
        idleWork: (@Sendable ([RunProfile]) async -> Bool)?,
        keepGoing: (@Sendable () async -> Bool)?,
        onEvent: @Sendable (RunEvent) -> Void
    ) async -> StopCause {
        setState(.on)
        defer { setState(.off) }
        let (logs, failedProfileName) = openLogs(for: profiles)
        if let failedProfileName {
            return .logUnwritable(profileName: failedProfileName)
        }
        defer { logs.values.forEach { $0.close() } }
        return await processQueue(
            profiles: profiles, logs: logs, watch: watch, refreshCategories: refreshCategories,
            idleWork: idleWork, keepGoing: keepGoing, onEvent: onEvent)
    }

    /// Opens one filing log for each profile, or returns nil when a log is unwritable.
    private func openLogs(for profiles: [RunProfile]) -> ([UUID: FilingLog], String?) {
        var logs: [UUID: FilingLog] = [:]
        for profile in profiles {
            do {
                let url = try FilingLog.containerLog(containerURL: containerURL, profileID: profile.scan.profileID)
                logs[profile.scan.profileID] = try FilingLog(fileURL: url)
            } catch {
                return (logs, profile.name)
            }
        }
        return (logs, nil)
    }

    /// Processes the available PDFs and handles watch-mode idle work.
    private func processQueue(
        profiles: [RunProfile], logs: [UUID: FilingLog], watch: Bool,
        refreshCategories: (@Sendable (RunProfile) async -> [FilingCategory]?)?,
        idleWork: (@Sendable ([RunProfile]) async -> Bool)?, keepGoing: (@Sendable () async -> Bool)?,
        onEvent: @Sendable (RunEvent) -> Void
    ) async -> StopCause {
        var current = profiles
        var skipped: Set<String> = []
        var idle = false
        while true {
            if pauseRequested || Task.isCancelled { return .paused }
            let queue = IntakeScan.scan(current.map(\.scan), skipPaths: skipped, now: Date())
            guard let next = queue.first,
                  let index = current.firstIndex(where: { $0.scan.profileID == next.profileID }),
                  let log = logs[next.profileID] else {
                if watch, !idle { idle = true; onEvent(.idle) }
                if let idleWork, await idleWork(current) { continue }
                guard watch else { return .finished }
                try? await Task.sleep(for: Self.watchInterval)
                continue
            }
            idle = false
            // CLERK-011-R14, R29: a scheduled check verifies again before each PDF.
            if let keepGoing, await !keepGoing() { return .paused }
            if let refreshCategories, let categories = await refreshCategories(current[index]) {
                current[index] = Self.replacing(categories: categories, in: current[index])
            }
            if let cause = await processOne(
                next.url, profileAt: index, in: &current, log: log, skipped: &skipped, onEvent: onEvent) {
                return cause
            }
        }
    }

    /// Processes one PDF and returns a stop cause when the run must end.
    private func processOne(
        _ pdf: URL, profileAt index: Int, in profiles: inout [RunProfile], log: FilingLog,
        skipped: inout Set<String>, onEvent: @Sendable (RunEvent) -> Void
    ) async -> StopCause? {
        let profile = profiles[index]
        onEvent(.processing(fileName: pdf.lastPathComponent, profileName: profile.name))
        do {
            let result = try await pipelineFor(profile, log).process(pdf, profile: profile.pipeline)
            // The history is a convenience: a PDF that is filed stays filed when its history line cannot be saved.
            _ = try? history?.add(HistoryEntry.moved(from: pdf, result: result, profile: profile, now: Date()))
            onEvent(.moved(result, profileName: profile.name))
            if let newName = result.newCategory {
                onEvent(.newCategory(newName, profileName: profile.name))
                profiles[index] = Self.adding(newName, to: profile)
            }
            return nil
        } catch StagedMoveError.logUnwritable { return .logUnwritable(profileName: profile.name)
        } catch StagedMoveError.diskFull { return .diskFull
        } catch StagedMoveError.fileStep(let reason) {
            keep(pdf, reason: reason, profile: profile, skipped: &skipped, onEvent: onEvent)
            return nil
        } catch StagedMoveError.sourceChanged {
            keep(pdf, reason: "The PDF changed during the move.", profile: profile, skipped: &skipped, onEvent: onEvent)
            return nil
        } catch is OllamaError { return .modelNotAvailable(modelName: profile.modelName)
        } catch {
            keep(pdf, reason: "The PDF could not be processed.", profile: profile, skipped: &skipped, onEvent: onEvent)
            return nil
        }
    }

    /// Reports `pdf` as left in place with `reason`, adds it to the history, and skips it for the rest of the run.
    private func keep(_ pdf: URL, reason: String, profile: RunProfile, skipped: inout Set<String>, onEvent: @Sendable (RunEvent) -> Void) {
        onEvent(.keptInPlace(fileName: pdf.lastPathComponent, reason: reason))
        _ = try? history?.add(HistoryEntry.kept(pdf, reason: reason, profile: profile, now: Date()))
        skipped.insert(pdf.path)
    }

    /// Returns `profile` with the supplied categories.
    private static func replacing(categories: [FilingCategory], in profile: RunProfile) -> RunProfile {
        var pipeline = profile.pipeline
        pipeline.categories = categories
        return RunProfile(name: profile.name, modelName: profile.modelName, scan: profile.scan, pipeline: pipeline)
    }

    /// Returns `profile` with a checked model category appended.
    private static func adding(_ name: String, to profile: RunProfile) -> RunProfile {
        let category = FilingCategory(
            id: UUID(), profileID: profile.scan.profileID, name: name, checked: true, removed: false, source: .model)
        var pipeline = profile.pipeline
        pipeline.categories.append(category)
        return RunProfile(name: profile.name, modelName: profile.modelName, scan: profile.scan, pipeline: pipeline)
    }
}
