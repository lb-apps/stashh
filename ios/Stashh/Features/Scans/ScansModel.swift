//
//  ScansModel.swift
//  Stashh
//

import Observation

/// The posts the person has sent, newest first.
@MainActor
@Observable
final class ScansModel {
    enum Phase: Equatable {
        case loading
        case ready([RecognitionSummary])
        case failed(isOffline: Bool)
    }

    private(set) var phase: Phase = .loading

    private let repository: any RecognitionsRepositoryProtocol

    /// As many as the backend gives at once.
    private static let limit = 50

    init(repository: any RecognitionsRepositoryProtocol) {
        self.repository = repository
    }

    /// Keeps what it had when the backend cannot be reached.
    func load() async {
        do {
            let recent = try await repository.recent(limit: Self.limit)
            guard !Task.isCancelled else { return }
            phase = .ready(Self.onePerPost(recent))
        } catch {
            guard !Task.isCancelled else { return }
            if case .ready = phase { return }
            phase = .failed(isOffline: error.isOffline)
        }
    }

    /// A post sent again brings the same places: the latest time stands for all of them.
    static func onePerPost(_ scans: [RecognitionSummary]) -> [RecognitionSummary] {
        var seen: Set<String> = []
        return scans.filter { scan in
            guard let post = scan.resultId else { return true }
            return seen.insert(post).inserted
        }
    }
}
