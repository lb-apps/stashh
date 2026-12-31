//
//  PlacesRepositoryProtocol.swift
//  Stashh
//

import Foundation

protocol PlacesRepositoryProtocol: Sendable {
    func list(limit: Int, cursor: String?, sort: String?, district: String?, category: String?) async throws(APIError) -> PaginatedResponse<[Place]>
    func get(id: String) async throws(APIError) -> Place
    func add(_ request: AddPlacesRequest) async throws(APIError) -> [AddPlaceResultEntry]
    func update(id: String, notes: String?) async throws(APIError) -> Place
    func delete(id: String) async throws(APIError)
    func all() async throws(APIError) -> [Place]
    func setVisited(id: String, visited: Bool) async throws(APIError)
    func photos(placeId: String, offset: Int, limit: Int, maxWidth: Int) async throws(APIError) -> PlacePhotosData
    func fetchNearbyPlaces(latitude: Double, longitude: Double, radiusM: Int, limit: Int, cursor: String?, category: String?) async throws(APIError) -> PaginatedResponse<[Place]>
}
