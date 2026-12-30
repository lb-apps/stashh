//
//  PlacePhotosTests.swift
//  StashhTests
//

import Testing
@testable import Stashh

/// A photo's first showing is a billed Google call, so what is asked for, and how often, matters.
@MainActor
struct PlacePhotosTests {

    @Test func `a place's photos come two at a time, each asked for once at the gallery's width`() async {
        let backend = PhotoBackend(photos: ["a", "b", "c", "d", "e"])
        let model = PlaceViewModel(place: .fixture(googlePlaceId: "g"), repository: backend)

        await model.loadMorePhotos()
        #expect(model.photos == ["a", "b"])
        #expect(model.photoCount == 5)

        await model.loadMorePhotos()
        await model.loadMorePhotos()
        await model.loadMorePhotos()
        #expect(model.photos == ["a", "b", "c", "d", "e"])
        #expect(model.pendingPhotos == 0)
        #expect(await backend.asked == ["0 1600", "2 1600", "4 1600"])
    }

    @Test func `a place Google does not know asks for nothing`() async {
        let backend = PhotoBackend(photos: ["a"])
        let model = PlaceViewModel(place: .fixture(), repository: backend)

        await model.loadMorePhotos()
        #expect(model.photoCount == 0)
        #expect(await backend.asked.isEmpty)
    }
}

private actor PhotoBackend: PlacesRepositoryProtocol {
    private let stored: [String]
    private(set) var asked: [String] = []

    init(photos: [String]) { stored = photos }

    func photos(placeId: String, offset: Int, limit: Int, maxWidth: Int) async throws(APIError) -> PlacePhotosData {
        asked.append("\(offset) \(maxWidth)")
        return PlacePhotosData(urls: Array(stored.dropFirst(offset).prefix(limit)), total: stored.count)
    }

    func all() async throws(APIError) -> [Place] { [] }
    func setVisited(id: String, visited: Bool) async throws(APIError) {}
    func update(id: String, notes: String?) async throws(APIError) -> Place { throw .placeNotFound }
    func delete(id: String) async throws(APIError) {}
    func list(limit: Int, cursor: String?, sort: String?, district: String?, category: String?) async throws(APIError) -> PaginatedResponse<[Place]> { throw .placeNotFound }
    func get(id: String) async throws(APIError) -> Place { throw .placeNotFound }
    func add(_ request: AddPlacesRequest) async throws(APIError) -> [AddPlaceResultEntry] { [] }
    func fetchNearbyPlaces(latitude: Double, longitude: Double, radiusM: Int, limit: Int, cursor: String?, category: String?) async throws(APIError) -> PaginatedResponse<[Place]> { throw .placeNotFound }
}
