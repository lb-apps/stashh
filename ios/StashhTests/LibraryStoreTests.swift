//
//  LibraryStoreTests.swift
//  StashhTests
//

import Foundation
import Testing
@testable import Stashh

@MainActor
@Suite("Library store")
struct LibraryStoreTests {
    private let backend = FakeBackend()
    private let snapshots = MemorySnapshots()
    private let analytics = RecordingAnalytics()

    private func openStore() async -> LibraryStore {
        let store = LibraryStore(placesRepository: backend, listsRepository: backend, snapshots: snapshots, analytics: analytics)
        await store.open(userId: "me")
        return store
    }

    init() async {
        await backend.set(
            places: [.fixture(id: "a", notes: "old", listIds: ["l"]), .fixture(id: "b")],
            lists: [.fixture(id: "l", placeCount: 1), .fixture(id: "m")]
        )
    }

    @Test("Opens with the backend's library and keeps it for next time")
    func opens() async {
        let store = await openStore()
        #expect(store.phase == .ready)
        #expect(store.places.count == 2)
        #expect(await snapshots.load(userId: "me")?.places.count == 2)
    }

    @Test("Offline it shows the last library, and says so only when asked to refresh")
    func offline() async {
        await snapshots.save(LibrarySnapshot(userId: "me", places: [.fixture(id: "kept")], lists: [], savedAt: .now))
        await backend.fail(with: .networkError(underlying: URLError(.notConnectedToInternet)))
        let store = await openStore()
        #expect(store.phase == .ready)
        #expect(store.places.map(\.id) == ["kept"])
        #expect(store.failure == nil)
        await store.refresh(isAsked: true)
        #expect(store.failure?.isOffline == true)
    }

    @Test("Offline with nothing kept is a failure to show")
    func offlineAndEmpty() async {
        await backend.fail(with: .networkError(underlying: URLError(.notConnectedToInternet)))
        #expect(await openStore().phase == .failed(isOffline: true))
    }

    @Test("Another person's library is never shown")
    func otherPerson() async {
        await snapshots.save(LibrarySnapshot(userId: "someone", places: [.fixture(id: "theirs")], lists: [], savedAt: .now))
        await backend.fail(with: .networkError(underlying: URLError(.notConnectedToInternet)))
        #expect(await openStore().places.isEmpty)
    }

    @Test("Leaving wipes the library from memory and disk")
    func closes() async {
        let store = await openStore()
        await store.close()
        #expect(store.places.isEmpty && store.lists.isEmpty)
        #expect(await snapshots.load(userId: "me") == nil)
    }

    @Test("Edits show, are sent and stay")
    func edits() async {
        let store = await openStore()
        #expect(await store.setVisited("a", true))
        #expect(await store.setNote("a", "  new "))
        #expect(await store.add("b", toList: "m"))
        #expect(store.place("a")?.visitedAt != nil)
        #expect(store.place("a")?.notes == "new")
        #expect(store.place("b")?.listIds == ["m"])
        #expect(store.list("m")?.placeCount == 1)
        #expect(await backend.calls == ["visited a true", "note a new", "add b m"])
        #expect(analytics.calls == [
            .track(.placeVisited(isVisited: true)), .track(.placeNoteSaved(hasNote: true)), .track(.placeAddedToList),
        ])
    }

    @Test("An empty note clears it")
    func clearsNote() async {
        let store = await openStore()
        #expect(await store.setNote("a", " \n"))
        #expect(store.place("a")?.notes == nil)
        #expect(await backend.calls == ["note a nil"])
    }

    @Test("A refused edit is taken back and reported")
    func rollsBack() async {
        let store = await openStore()
        await backend.fail(with: .serverError(statusCode: 500, message: "", code: "X"))
        #expect(await !store.setVisited("a", true))
        #expect(await !store.setNote("a", "new"))
        #expect(await !store.add("b", toList: "m"))
        #expect(await !store.remove("a"))
        #expect(store.place("a")?.visitedAt == nil)
        #expect(store.place("a")?.notes == "old")
        #expect(store.place("b")?.listIds == [])
        #expect(store.list("m")?.placeCount == 0)
        #expect(store.list("l")?.placeCount == 1)
        #expect(store.failure != nil)
        #expect(analytics.calls.isEmpty)
    }

    @Test("Taking one edit back leaves the others")
    func keepsOtherEdits() async {
        let store = await openStore()
        #expect(await store.setVisited("a", true))
        await backend.fail(with: .serverError(statusCode: 500, message: "", code: "X"))
        #expect(await !store.setNote("a", "new"))
        #expect(store.place("a")?.visitedAt != nil)
    }

    @Test("Removing takes the place out of its lists; one already gone counts as removed")
    func removes() async {
        let store = await openStore()
        #expect(await store.remove("a"))
        #expect(store.place("a") == nil)
        #expect(store.list("l")?.placeCount == 0)
        await backend.fail(with: .placeNotFound)
        #expect(await store.remove("b"))
        #expect(store.places.isEmpty)
        #expect(store.failure == nil)
    }

    @Test("A place someone already filed counts as filed")
    func alreadyInList() async {
        let store = await openStore()
        await backend.fail(with: .placeAlreadyInList)
        #expect(await store.add("b", toList: "m"))
        #expect(store.place("b")?.listIds == ["m"])
    }

    @Test("Taken out of a list, a place stays in the library and in its other lists")
    func removesFromList() async {
        let store = await openStore()
        #expect(await store.add("a", toList: "m"))
        #expect(await store.remove("a", fromList: "l"))
        #expect(store.place("a")?.listIds == ["m"])
        #expect(store.list("l")?.placeCount == 0)
        #expect(store.list("m")?.placeCount == 1)
        #expect(await backend.calls == ["add a m", "unlist a l"])
        // Not in the list: nothing to send.
        #expect(await store.remove("a", fromList: "l"))
        #expect(await backend.calls.count == 2)
    }

    @Test("A refused one goes back into the list; one someone already took out counts as out")
    func removesFromListFailing() async {
        let store = await openStore()
        await backend.fail(with: .serverError(statusCode: 500, message: "", code: "X"))
        #expect(await !store.remove("a", fromList: "l"))
        #expect(store.place("a")?.listIds == ["l"])
        #expect(store.list("l")?.placeCount == 1)
        #expect(store.failure != nil)

        store.failure = nil
        await backend.fail(with: .listPlaceNotFound)
        #expect(await store.remove("a", fromList: "l"))
        #expect(store.place("a")?.listIds == [])
        #expect(store.failure == nil)
    }

    @Test("The backend's list errors are told apart", arguments: [
        ("USER_LIST_PLACE_DUPLICATE", 409, "place.alreadyInList"), ("USER_LIST_PLACE_NOT_FOUND", 404, "listPlace.notFound"),
        ("USER_LIST_NOT_FOUND", 404, "list.notFound"),
    ])
    func listErrors(code: String, status: Int, name: String) {
        let isRight = switch APIError.from(code: code, message: "", statusCode: status) {
        case .placeAlreadyInList: name == "place.alreadyInList"
        case .listPlaceNotFound: name == "listPlace.notFound"
        case .listNotFound: name == "list.notFound"
        default: false
        }
        #expect(isRight)
    }

    @Test("A new list comes first, with its place in it; a refused one leaves nothing")
    func createsList() async throws {
        let store = await openStore()
        let list = try await store.createList(title: "Brunch", description: nil, placeId: "b")
        #expect(store.lists.first?.id == list.id)
        #expect(store.place("b")?.listIds == [list.id])
        #expect(analytics.calls == [.track(.listCreated(entry: .place))])

        await backend.fail(with: .serverError(statusCode: 500, message: "", code: "X"))
        await #expect(throws: APIError.self) { _ = try await store.createList(title: "No", description: nil, placeId: nil) }
        #expect(store.lists.count == 3)
        // The failure must not hold back the next refresh.
        await backend.fail(with: nil)
        await store.refresh()
        #expect(store.lists.count == 2)
    }
}

// MARK: - Fakes

private actor MemorySnapshots: LibrarySnapshotStoring {
    private var snapshot: LibrarySnapshot?
    func load(userId: String) -> LibrarySnapshot? { snapshot?.userId == userId ? snapshot : nil }
    func save(_ snapshot: LibrarySnapshot) { self.snapshot = snapshot }
    func clear() { snapshot = nil }
}

private actor FakeBackend: PlacesRepositoryProtocol, ListsRepositoryProtocol {
    private var places: [Place] = []
    private var lists: [PlaceList] = []
    private var error: APIError?
    private(set) var calls: [String] = []

    func set(places: [Place], lists: [PlaceList]) {
        self.places = places
        self.lists = lists
    }

    func fail(with error: APIError?) { self.error = error }

    private func record(_ call: String) throws(APIError) {
        if let error { throw error }
        calls.append(call)
    }

    private func check() throws(APIError) {
        if let error { throw error }
    }

    // Places
    func all() async throws(APIError) -> [Place] { try check(); return places }
    func setVisited(id: String, visited: Bool) async throws(APIError) { try record("visited \(id) \(visited)") }
    func update(id: String, notes: String?) async throws(APIError) -> Place {
        try record("note \(id) \(notes ?? "nil")")
        return .fixture(id: id, notes: notes)
    }
    func delete(id: String) async throws(APIError) { try record("delete \(id)") }
    func list(limit: Int, cursor: String?, sort: String?, district: String?, category: String?) async throws(APIError) -> PaginatedResponse<[Place]> { throw .unauthorized }
    func get(id: String) async throws(APIError) -> Place { throw .placeNotFound }
    func add(_ request: AddPlacesRequest) async throws(APIError) -> [AddPlaceResultEntry] { [] }
    func photos(placeId: String, offset: Int, limit: Int, maxWidth: Int) async throws(APIError) -> PlacePhotosData { PlacePhotosData(urls: [], total: 0) }
    func fetchNearbyPlaces(latitude: Double, longitude: Double, radiusM: Int, limit: Int, cursor: String?, category: String?) async throws(APIError) -> PaginatedResponse<[Place]> { throw .unauthorized }

    // Lists
    func list() async throws(APIError) -> [PlaceList] { try check(); return lists }
    func create(body: CreateListRequest) async throws(APIError) -> PlaceList {
        try record("create \(body.title)")
        return .fixture(id: "new", title: body.title, placeCount: body.placeIds?.count ?? 0)
    }
    func update(id: String, body: UpdateListRequest) async throws(APIError) -> PlaceList {
        try record("rename \(id)")
        return .fixture(id: id, title: body.title)
    }
    func get(id: String) async throws(APIError) -> PlaceList { throw .unauthorized }
    func places(listId: String, limit: Int, cursor: String?) async throws(APIError) -> PaginatedResponse<[ListPlaceItem]> { throw .unauthorized }
    func addPlace(listId: String, placeId: String) async throws(APIError) -> AddListPlaceResult {
        try record("add \(placeId) \(listId)")
        return AddListPlaceResult(listPlaceId: "x", listId: listId, placeId: placeId, createdAt: .now)
    }
    func removePlace(listId: String, listPlaceId: String) async throws(APIError) {}
    func removePlace(listId: String, placeId: String) async throws(APIError) { try record("unlist \(placeId) \(listId)") }
}
