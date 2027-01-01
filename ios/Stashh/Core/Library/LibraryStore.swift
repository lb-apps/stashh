//
//  LibraryStore.swift
//  Stashh
//

import Foundation
import Observation

// MARK: - LibraryStore

/// The person's whole library: the one source for home, the map, search and every page.
///
/// It shows the last snapshot at once and refreshes behind it. Edits show on tap; one the backend
/// refuses is taken back and reported through `failure`.
@MainActor
@Observable
final class LibraryStore {

    // MARK: State

    enum Phase: Equatable {
        /// Nothing to show yet.
        case loading
        /// Something is on screen, from the snapshot or the backend.
        case ready
        /// Nothing to show and the backend could not be reached.
        case failed(isOffline: Bool)
    }

    private(set) var phase: Phase = .loading
    private(set) var index = LibraryIndex(places: [])
    private(set) var lists: [PlaceList] = []
    /// The last thing the person asked for that did not work, until it is shown.
    var failure: APIError?

    var places: [Place] { index.newest }
    var isEmpty: Bool { phase == .ready && places.isEmpty }

    func place(_ id: String) -> Place? { index.byId[id] }
    func list(_ id: String) -> PlaceList? { lists.first { $0.id == id } }

    // MARK: Dependencies

    private let placesRepository: any PlacesRepositoryProtocol
    private let listsRepository: any ListsRepositoryProtocol
    private let snapshots: any LibrarySnapshotStoring
    private let analytics: any Analytics

    private var userId: String?
    private var refreshTask: Task<APIError?, Never>?
    /// Counts edits, so a refresh that started before one does not undo it.
    private var edits = 0
    private var editsInFlight = 0

    init(
        placesRepository: any PlacesRepositoryProtocol,
        listsRepository: any ListsRepositoryProtocol,
        snapshots: any LibrarySnapshotStoring,
        analytics: any Analytics
    ) {
        self.placesRepository = placesRepository
        self.listsRepository = listsRepository
        self.snapshots = snapshots
        self.analytics = analytics
    }

    // MARK: - Session

    /// Opens a person's library: the snapshot first, then the backend's.
    func open(userId: String) async {
        guard self.userId != userId else { return }
        self.userId = userId
        if let snapshot = await snapshots.load(userId: userId), self.userId == userId {
            show(places: snapshot.places, lists: snapshot.lists)
        }
        await refresh()
    }

    /// The next person on this device must not see this one's places.
    func close() async {
        refreshTask?.cancel()
        refreshTask = nil
        userId = nil
        phase = .loading
        index = LibraryIndex(places: [])
        lists = []
        failure = nil
        await snapshots.clear()
    }

    // MARK: - Loading

    /// Loads the library again. Calls made while one is running wait for that one. When the person
    /// asked for it (pulled down), a failure is said; otherwise what is on screen simply stays.
    func refresh(isAsked: Bool = false) async {
        let task = refreshTask ?? Task { await load() }
        refreshTask = task
        let error = await task.value
        if refreshTask == task { refreshTask = nil }
        if isAsked, phase == .ready, let error { failure = error }
    }

    private func load() async -> APIError? {
        guard let userId else { return nil }
        let editsAtStart = edits
        do {
            async let places = placesRepository.all()
            async let lists = listsRepository.list()
            let loaded = try await (places, lists)
            guard !Task.isCancelled, self.userId == userId else { return nil }
            if edits == editsAtStart, editsInFlight == 0 {
                show(places: loaded.0, lists: loaded.1)
                await saveSnapshot()
            } else {
                // An edit landed meanwhile; its own refresh brings the rest.
                phase = .ready
            }
            return nil
        } catch {
            guard !Task.isCancelled, self.userId == userId else { return nil }
            let error = error as? APIError ?? .networkError(underlying: error)
            if phase != .ready { phase = .failed(isOffline: error.isOffline) }
            return error
        }
    }

    private func show(places: [Place], lists: [PlaceList]) {
        if places.newestFirst() != index.newest { index = LibraryIndex(places: places) }
        if lists != self.lists { self.lists = lists }
        if phase != .ready { phase = .ready }
    }

    private func saveSnapshot() async {
        guard let userId else { return }
        await snapshots.save(LibrarySnapshot(userId: userId, places: places, lists: lists, savedAt: .now))
    }

    // MARK: - Edits

    /// Marks a place as been to, or not.
    @discardableResult
    func setVisited(_ placeId: String, _ visited: Bool) async -> Bool {
        let saved = await edit(placeId) { $0.visitedAt = visited ? .now : nil } undo: { $0.visitedAt = $1.visitedAt } send: { [placesRepository] in
            try await placesRepository.setVisited(id: placeId, visited: visited)
        }
        if saved { analytics.track(.placeVisited(isVisited: visited)) }
        return saved
    }

    /// Saves the person's own note; an empty one clears it.
    @discardableResult
    func setNote(_ placeId: String, _ text: String) async -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = trimmed.isEmpty ? nil : trimmed
        let saved = await edit(placeId) { $0.notes = note } undo: { $0.notes = $1.notes } send: { [placesRepository] in
            _ = try await placesRepository.update(id: placeId, notes: note)
        }
        if saved { analytics.track(.placeNoteSaved(hasNote: note != nil)) }
        return saved
    }

    /// Files a place into a list.
    @discardableResult
    func add(_ placeId: String, toList listId: String) async -> Bool {
        guard let place = place(placeId), !place.listIds.contains(listId) else { return true }
        changeCount(of: listId, by: 1)
        let added = await edit(placeId) { $0.listIds.append(listId) } undo: { place, _ in
            place.listIds.removeAll { $0 == listId }
        } send: { [listsRepository] in
            do {
                _ = try await listsRepository.addPlace(listId: listId, placeId: placeId)
            } catch APIError.placeAlreadyInList {
                // Someone else (the DM, another device) filed it first: what was asked is true.
            }
        }
        if added { analytics.track(.placeAddedToList) } else { changeCount(of: listId, by: -1) }
        return added
    }

    /// Takes a place out of one list; it stays in the library and in the others.
    @discardableResult
    func remove(_ placeId: String, fromList listId: String) async -> Bool {
        guard let place = place(placeId), place.listIds.contains(listId) else { return true }
        changeCount(of: listId, by: -1)
        let removed = await edit(placeId) { $0.listIds.removeAll { $0 == listId } } undo: { place, _ in
            if !place.listIds.contains(listId) { place.listIds.append(listId) }
        } send: { [listsRepository] in
            do {
                try await listsRepository.removePlace(listId: listId, placeId: placeId)
            } catch APIError.listPlaceNotFound {
                // Someone else (the DM, another device) took it out first: what was asked is true.
            }
        }
        if !removed { changeCount(of: listId, by: 1) }
        return removed
    }

    /// Takes a place off the map and out of every list.
    @discardableResult
    func remove(_ placeId: String) async -> Bool {
        guard let removed = place(placeId) else { return true }
        beginEdit()
        replacePlaces(places.filter { $0.id != placeId })
        for listId in removed.listIds { changeCount(of: listId, by: -1) }
        do {
            try await placesRepository.delete(id: placeId)
            analytics.track(.placeRemoved)
            await endEdit()
            return true
        } catch APIError.placeNotFound {
            await endEdit()
            return true
        } catch {
            replacePlaces(places + [removed])
            for listId in removed.listIds { changeCount(of: listId, by: 1) }
            fail(error)
            return false
        }
    }

    /// Starts a list, with a place already in it when one is given. Waits for the backend: the list
    /// has no id before that.
    func createList(title: String, description: String?, placeId: String?) async throws(APIError) -> PlaceList {
        beginEdit()
        do {
            let list = try await listsRepository.create(
                body: CreateListRequest(title: title, description: description, placeIds: placeId.map { [$0] })
            )
            analytics.track(.listCreated(entry: placeId == nil ? .empty : .place))
            lists.insert(list, at: 0)
            if let placeId { change(placeId) { $0.listIds.append(list.id) } }
            await endEdit()
            return list
        } catch {
            editsInFlight -= 1
            throw error
        }
    }

    func updateList(_ id: String, title: String, description: String?) async throws(APIError) {
        beginEdit()
        do {
            let updated = try await listsRepository.update(id: id, body: UpdateListRequest(title: title, description: description))
            if let position = lists.firstIndex(where: { $0.id == id }) { lists[position] = updated }
            await endEdit()
        } catch {
            editsInFlight -= 1
            throw error
        }
    }

    // MARK: - Optimistic edits

    /// Shows the change, sends it, and undoes only that change when the backend refuses it, so
    /// other edits made meanwhile stay.
    private func edit(
        _ placeId: String,
        _ apply: (inout Place) -> Void,
        undo: (inout Place, Place) -> Void,
        send: () async throws -> Void
    ) async -> Bool {
        guard let before = place(placeId) else { return false }
        beginEdit()
        change(placeId, apply)
        do {
            try await send()
            await endEdit()
            return true
        } catch {
            change(placeId) { undo(&$0, before) }
            fail(error)
            return false
        }
    }

    private func change(_ placeId: String, _ apply: (inout Place) -> Void) {
        var next = places
        guard let position = next.firstIndex(where: { $0.id == placeId }) else { return }
        apply(&next[position])
        replacePlaces(next)
    }

    private func replacePlaces(_ places: [Place]) {
        index = LibraryIndex(places: places)
    }

    private func changeCount(of listId: String, by delta: Int) {
        guard let position = lists.firstIndex(where: { $0.id == listId }) else { return }
        lists[position].placeCount = max(0, lists[position].placeCount + delta)
    }

    private func beginEdit() {
        edits += 1
        editsInFlight += 1
    }

    private func endEdit() async {
        editsInFlight -= 1
        await saveSnapshot()
    }

    private func fail(_ error: any Error) {
        editsInFlight -= 1
        failure = error as? APIError ?? .networkError(underlying: error)
    }
}
