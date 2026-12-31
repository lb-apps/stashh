//
//  WidgetTests.swift
//  StashhTests
//

import Foundation
import Testing
@testable import Stashh

@Suite("What the widgets rely on")
struct WidgetTests {

    @Test func `a place link survives the trip through a URL`() throws {
        let link = PlaceLink(placeId: "3f1c2b6a-0000-4000-8000-000000000001")
        #expect(PlaceLink(url: try #require(link.url)) == link)
    }

    @Test(arguments: ["https://stashh.me/app/a/abc", "stashh://list/1", "stashh://place", "stashh://place/1/2"])
    func `other links are not places`(text: String) throws {
        #expect(PlaceLink(url: try #require(URL(string: text))) == nil)
    }

    @Test func `the library on disk is read without knowing whose it is, until sign-out`() async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }

        try await confirmation("told on save and on clear", expectedCount: 2) { changed in
            let file = LibrarySnapshotFile(directory: folder) { changed() }
            await file.save(LibrarySnapshot(userId: "a", places: [], lists: [], savedAt: .now))

            #expect(await LibrarySnapshotFile(directory: folder).latest()?.userId == "a")
            #expect(await file.load(userId: "b") == nil)

            await file.clear()
            #expect(await file.latest() == nil)
        }
    }
}
