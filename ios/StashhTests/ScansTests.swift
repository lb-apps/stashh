//
//  ScansTests.swift
//  StashhTests
//

import Foundation
import Testing
import UIKit
@testable import Stashh

@MainActor
@Suite("Recent scans")
struct ScansTests {
    @Test("A post sent again is one row, at its latest time; attempts without a result all stay")
    func onePerPost() {
        let scans: [RecognitionSummary] = [
            .fixture(id: "a", resultId: "reel"), .fixture(id: "b", status: .failed),
            .fixture(id: "c", resultId: "reel"), .fixture(id: "d", status: .failed), .fixture(id: "e", resultId: "post"),
        ]
        #expect(ScansModel.onePerPost(scans).map(\.id) == ["a", "b", "d", "e"])
    }

    @Test("A post's places are the library's, in the post's order, and the rest are named")
    func foundPlaces() {
        let scan = RecognitionSummary.fixture(id: "a", placeCount: 4, places: [
            RecognitionPlace(name: "Petra", googlePlaceId: "g2"),
            RecognitionPlace(name: "Mums", googlePlaceId: "gone"),
            RecognitionPlace(name: "Kont", googlePlaceId: "g1"),
            RecognitionPlace(name: "Petra Roasting", googlePlaceId: "g2"),
        ])
        let library: [Place] = [.fixture(id: "1", googlePlaceId: "g1"), .fixture(id: "2", googlePlaceId: "g2")]
        let found = FoundPlaces(scan: scan, library: library)
        #expect(found.saved.map(\.id) == ["2", "1"])
        #expect(found.missing == ["Mums"])
    }

    @Test("What was loaded stays when the next look fails")
    func keepsLoaded() async {
        let repository = Repository([.success([.fixture(id: "a")]), .failure(.rateLimited)])
        let model = ScansModel(repository: repository)
        await model.load()
        await model.load()
        #expect(model.phase == .ready([.fixture(id: "a")]))
    }

    @Test("A first look that fails says so")
    func fails() async {
        let model = ScansModel(repository: Repository([.failure(.networkError(underlying: URLError(.notConnectedToInternet)))]))
        await model.load()
        #expect(model.phase == .failed(isOffline: true))
    }

    private actor Repository: RecognitionsRepositoryProtocol {
        private var answers: [Result<[RecognitionSummary], APIError>]
        init(_ answers: [Result<[RecognitionSummary], APIError>]) { self.answers = answers }

        func recent(limit: Int) async throws(APIError) -> [RecognitionSummary] { try answers.removeFirst().get() }
        func enqueue(sourceURL: String) async throws(APIError) -> RecognitionEnqueued { throw .forbidden }
        func status(id: String) async throws(APIError) -> Recognition { throw .forbidden }
        func result(resultId: String) async throws(APIError) -> RecognitionResult { throw .forbidden }
        func commit(id: String) async throws(APIError) -> RecognitionCommitResult { throw .forbidden }
    }
}

@Suite("Profile photo")
struct AccountPhotoTests {
    @Test("A picked photo is reduced before it is sent")
    func reduces() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let large = UIGraphicsImageRenderer(size: CGSize(width: 3200, height: 2400), format: format).image { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 3200, height: 2400))
        }
        let picked = try #require(large.pngData())
        let sent = try #require(UIImage(data: try await AccountPhoto.jpeg(from: picked)))
        #expect(sent.size == CGSize(width: 1600, height: 1200))
    }

    @Test("A file that is no photo is refused")
    func refuses() async {
        await #expect(throws: URLError.self) { try await AccountPhoto.jpeg(from: Data("hello".utf8)) }
    }
}
