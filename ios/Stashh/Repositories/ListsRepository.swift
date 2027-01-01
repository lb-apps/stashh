//
//  ListsRepository.swift
//  Stashh
//

import Foundation

struct ListsRepository: ListsRepositoryProtocol, Sendable {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func list() async throws(APIError) -> [PlaceList] {
        try await client.request(.lists(), as: [PlaceList].self)
    }

    func get(id: String) async throws(APIError) -> PlaceList {
        try await client.request(.list(id: id), as: PlaceList.self)
    }

    func create(body: CreateListRequest) async throws(APIError) -> PlaceList {
        try await client.request(.createList(body: body), as: PlaceList.self)
    }

    func update(id: String, body: UpdateListRequest) async throws(APIError) -> PlaceList {
        try await client.request(.updateList(id: id, body: body), as: PlaceList.self)
    }

    func delete(id: String) async throws(APIError) {
        try await client.requestVoid(.deleteList(id: id))
    }

    func places(
        listId: String,
        limit: Int = 20,
        cursor: String? = nil
    ) async throws(APIError) -> PaginatedResponse<[ListPlaceItem]> {
        // Backend returns { items: [...] } wrapped in the envelope; items is the array.
        let paged = try await client.requestPaginated(
            .listPlaces(listId: listId, limit: limit, cursor: cursor),
            as: ListPlacesData.self
        )
        return PaginatedResponse(data: paged.data.items, pagination: paged.pagination)
    }

    func addPlace(listId: String, placeId: String) async throws(APIError) -> AddListPlaceResult {
        // Returns { list_place_id, list_id, place_id, created_at }
        try await client.request(.addListPlace(listId: listId, placeId: placeId), as: AddListPlaceResult.self)
    }

    func removePlace(listId: String, listPlaceId: String) async throws(APIError) {
        try await client.requestVoid(.removeListPlace(listId: listId, listPlaceId: listPlaceId))
    }

    /// The backend removes an entry by its own id, which the library does not carry, so the list is
    /// read for it first, a hundred to a page.
    func removePlace(listId: String, placeId: String) async throws(APIError) {
        var cursor: String?
        repeat {
            let page = try await places(listId: listId, limit: 100, cursor: cursor)
            if let entry = page.data.first(where: { $0.placeId == placeId }) {
                return try await removePlace(listId: listId, listPlaceId: entry.listPlaceId)
            }
            cursor = page.pagination?.hasMore == true ? page.pagination?.nextCursor : nil
        } while cursor != nil
        throw .listPlaceNotFound
    }
}

// MARK: - ListPlacesData

/// Backend wrapper for GET /lists/{id}/places: { items: [...] }
private struct ListPlacesData: Decodable, Sendable {
    let items: [ListPlaceItem]
}
