//
//  AnalysisTests.swift
//  StashhTests
//

import Foundation
import Testing
@testable import Stashh

@Suite("Shared link")
struct SourceLinkTests {
    @Test("A post is found in what was shared", arguments: [
        ("https://www.instagram.com/reel/DAbc-1_2/?igsh=xyz==", "https://www.instagram.com/reel/DAbc-1_2"),
        ("https://instagram.com/some.user/p/DAbc/", "https://www.instagram.com/some.user/p/DAbc"),
        ("Bak: https://www.instagram.com/reels/DAbc harika", "https://www.instagram.com/reels/DAbc"),
        ("https://vt.tiktok.com/ZS123abc/", "https://vt.tiktok.com/ZS123abc/"),
        ("東京 https://www.tiktok.com/@user/video/72?lang=ja", "https://www.tiktok.com/@user/video/72?lang=ja"),
    ])
    func found(_ text: String, _ url: String) {
        #expect(SourceLink(in: text)?.url == url)
    }

    @Test("Anything else is not one", arguments: [
        "", "hello", "https://www.instagram.com/some.user/", "https://www.instagram.com/stories/user/123",
        "https://example.com/reel/DAbc", "https://nottiktok.com/@user/video/72",
    ])
    func notFound(_ text: String) {
        #expect(SourceLink(in: text) == nil)
    }
}

@Suite("Analysis answers")
struct RecognitionDecodingTests {
    @Test("A used-up allowance says when the next analysis opens")
    func quota() {
        let error = APIError.from(
            code: "RECOGNITION_QUOTA", message: "", statusCode: 429,
            details: ["plan": "free", "daily_limit": 3, "next_free_at": "2026-11-26T09:00:00+00:00"]
        )
        guard case .recognitionQuota(let date) = error else { Issue.record("\(error)"); return }
        #expect(date == Date(timeIntervalSince1970: 1_795_683_600))
    }

    @Test("Every status the backend knows is read", arguments: [
        ("queued", false), ("processing", false), ("completed", true), ("committed", true),
        ("cancelled", true), ("failed", true), ("expired", true),
    ])
    func statuses(_ raw: String, _ isSettled: Bool) throws {
        #expect(try #require(RecognitionStatus(rawValue: raw)).isSettled == isSettled)
    }
}

@MainActor
@Suite("Following analyses")
struct AnalysisStoreTests {
    /// Answers each look with the next step of the script; the last one stays.
    private actor Repository: RecognitionsRepositoryProtocol {
        private var script: [[RecognitionSummary]]
        private let errorCode: RecognitionErrorCode?
        private(set) var looks = 0

        init(_ script: [[RecognitionSummary]], errorCode: RecognitionErrorCode? = nil) {
            self.script = script
            self.errorCode = errorCode
        }

        func recent(limit: Int) async throws(APIError) -> [RecognitionSummary] {
            looks += 1
            return script.count > 1 ? script.removeFirst() : script[0]
        }

        func status(id: String) async throws(APIError) -> Recognition {
            Recognition(
                recognitionId: id, status: .failed, stage: nil, resultId: nil, places: nil,
                errorCode: errorCode, createdAt: .now, finishedAt: .now
            )
        }

        func enqueue(sourceURL: String) async throws(APIError) -> RecognitionEnqueued { throw .forbidden }
        func result(resultId: String) async throws(APIError) -> RecognitionResult { throw .forbidden }
        func commit(id: String) async throws(APIError) -> RecognitionCommitResult { throw .forbidden }
    }

    private func analysis(_ id: String, _ status: RecognitionStatus, places: Int = 0) -> RecognitionSummary {
        RecognitionSummary(
            recognitionId: id, status: status, stage: nil, sourceThumbnailUrl: nil, authorUsername: nil,
            resultId: nil, placeCount: places, createdAt: .distantPast, finishedAt: nil
        )
    }

    private func shared(_ ids: String...) throws -> SharedAnalyses {
        let shared = SharedAnalyses(defaults: try #require(UserDefaults(suiteName: "tests.\(UUID().uuidString)")))
        ids.forEach(shared.add)
        return shared
    }

    @Test("One seen running loads the library when it ends, and leaves")
    func lands() async throws {
        let repository = Repository([[analysis("a", .queued)], [analysis("a", .processing)], [analysis("a", .completed, places: 2)]])
        var loads = 0
        let store = AnalysisStore(repository: repository, shared: try shared(), interval: .zero) { loads += 1 }
        await store.run()
        #expect(loads == 1)
        #expect(store.landings == 1)
        #expect(store.isEmpty)
        #expect(await repository.looks == 3)
    }

    @Test("Old analyses are not news")
    func ignoresOld() async throws {
        let repository = Repository([[analysis("a", .completed, places: 2), analysis("b", .failed)]])
        var loads = 0
        let store = AnalysisStore(repository: repository, shared: try shared(), interval: .zero) { loads += 1 }
        await store.run()
        #expect(loads == 0)
        #expect(store.isEmpty)
        #expect(await repository.looks == 1)
    }

    @Test("One shared while the app was closed is told, once, until it is dismissed")
    func tellsSharedFailure() async throws {
        let repository = Repository([[analysis("a", .failed)]], errorCode: .isPrivate)
        let store = AnalysisStore(repository: repository, shared: try shared("a"), interval: .zero) {}
        await store.run()
        await store.run()
        #expect(store.failures == [.init(id: "a", reason: .isPrivate)])
        store.dismiss(store.failures[0])
        await store.run()
        #expect(store.isEmpty)
    }

    @Test("A post without a place is told as that")
    func nothingFound() async throws {
        let repository = Repository([[analysis("a", .completed)]])
        let store = AnalysisStore(repository: repository, shared: try shared("a"), interval: .zero) {}
        await store.run()
        #expect(store.failures.map(\.reason) == [.nothingFound])
    }

    @Test("Somebody else's shared analysis is forgotten")
    func forgetsUnknown() async throws {
        let repository = Repository([[]])
        let store = AnalysisStore(repository: repository, shared: try shared("a"), interval: .zero) {}
        await store.run()
        #expect(store.isEmpty)
        #expect(await repository.looks == 1)
    }
}
