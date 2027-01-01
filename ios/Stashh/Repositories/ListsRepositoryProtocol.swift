//
//  ListsRepositoryProtocol.swift
//  Stashh
//

import Foundation

protocol ListsRepositoryProtocol: Sendable {
    func list() async throws(APIError) -> [PlaceList]
    func get(id: String) async throws(APIError) -> PlaceList
    func create(body: CreateListRequest) async throws(APIError) -> PlaceList
    func update(id: String, body: UpdateListRequest) async throws(APIError) -> PlaceList
    func delete(id: String) async throws(APIError)
    func places(listId: String, limit: Int, cursor: String?) async throws(APIError) -> PaginatedResponse<[ListPlaceItem]>
    func addPlace(listId: String, placeId: String) async throws(APIError) -> AddListPlaceResult
    func removePlace(listId: String, listPlaceId: String) async throws(APIError)
    /// Throws `listPlaceNotFound` when the place is not in the list.
    func removePlace(listId: String, placeId: String) async throws(APIError)
}
