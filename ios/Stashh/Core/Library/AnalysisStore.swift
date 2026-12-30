//
//  AnalysisStore.swift
//  Stashh
//

import Foundation
import Observation

/// The analyses under way, wherever they were started: the share sheet or a DM. Followed while the
/// app is in front, until the last one ends.
@MainActor
@Observable
final class AnalysisStore {
    /// An analysis that ended without a place.
    struct Failure: Identifiable, Equatable {
        enum Reason { case nothingFound, isPrivate, temporarilyUnavailable, unreadable }

        let id: String
        let reason: Reason
    }

    private(set) var running: [RecognitionSummary] = []
    /// Until the person closes them.
    private(set) var failures: [Failure] = []
    /// Goes up each time an analysis brings places.
    private(set) var landings = 0

    var isEmpty: Bool { running.isEmpty && failures.isEmpty }

    // MARK: Dependencies

    private let repository: any RecognitionsRepositoryProtocol
    private let shared: SharedAnalyses
    private let interval: Duration
    /// Loads the library again, so the places are there before their analysis leaves.
    private let onLanding: @MainActor () async -> Void

    /// Seen running or started from the share sheet; how each ends is news.
    private var watched: Set<String> = []
    private var following: Task<Void, Never>?

    /// How far back to look: more than anyone has under way at once.
    private static let depth = 10

    init(
        repository: any RecognitionsRepositoryProtocol,
        shared: SharedAnalyses = SharedAnalyses(),
        interval: Duration = .seconds(2),
        onLanding: @escaping @MainActor () async -> Void
    ) {
        self.repository = repository
        self.shared = shared
        self.interval = interval
        self.onLanding = onLanding
    }

    // MARK: - Following

    func follow() {
        following?.cancel()
        following = Task { await run() }
    }

    func pause() {
        following?.cancel()
        following = nil
    }

    func clear() {
        pause()
        running = []
        failures = []
        watched = []
        _ = shared.take()
    }

    func dismiss(_ failure: Failure) {
        failures.removeAll { $0.id == failure.id }
    }

    /// Looks until nothing is under way. A look that fails is tried again only while something is.
    func run() async {
        watched.formUnion(shared.take())
        repeat {
            if let recent = try? await repository.recent(limit: Self.depth) {
                guard !Task.isCancelled else { return }
                await show(recent)
            }
            guard !watched.isEmpty else { return }
            try? await Task.sleep(for: interval)
        } while !Task.isCancelled
    }

    private func show(_ recent: [RecognitionSummary]) async {
        let underWay = recent.filter { !$0.status.isSettled }
        watched.formUnion(underWay.map(\.id))
        let ended = recent.filter { $0.status.isSettled && watched.contains($0.id) }

        if ended.contains(where: { $0.placeCount > 0 }) {
            await onLanding()
            landings += 1
        }
        for summary in ended where summary.placeCount == 0 {
            let failure = Failure(id: summary.id, reason: await reason(for: summary))
            if !failures.contains(where: { $0.id == failure.id }) { failures.append(failure) }
        }
        // One that is no longer among the latest is somebody else's or long over.
        watched = Set(underWay.map(\.id))
        if running != underWay { running = underWay }
    }

    private func reason(for summary: RecognitionSummary) async -> Failure.Reason {
        guard summary.status != .completed, summary.status != .committed else { return .nothingFound }
        return switch (try? await repository.status(id: summary.id))?.errorCode {
        case .isPrivate: .isPrivate
        case .temporarilyUnavailable: .temporarilyUnavailable
        case .unreadable, nil: .unreadable
        }
    }
}
