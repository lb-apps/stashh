//
//  PlaceViewModel.swift
//  Stashh
//

import Foundation
import Observation

/// A place's own state while its sheet is up: its photos, two at a time, and the note being written.
@MainActor
@Observable
final class PlaceViewModel {

    /// Photos asked for at a time, and the most a place shows. A photo's first showing is a billed
    /// Google call, so the next ones wait until the strip scrolls to them.
    private static let page = 2
    private static let limit = 8
    /// The widest Stashh keeps, for the gallery's zoom. One file serves the strip too: asking for a
    /// photo again while the backend is still keeping it would be a second billed Google call.
    private static let maxWidth = 1600

    private(set) var photos: [String] = []
    /// Photos on their way or not asked for yet, drawn as empty frames at the end of the strip.
    private(set) var pendingPhotos = 0
    /// How many photos the place shows once all are here.
    var photoCount: Int { max(photos.count, total) }

    private let place: Place
    private let repository: any PlacesRepositoryProtocol
    private var nextOffset: Int? = 0
    private var isLoading = false
    private var total = 0

    init(place: Place, repository: any PlacesRepositoryProtocol) {
        self.place = place
        self.repository = repository
        // Google has photos only for a place it knows.
        if place.googlePlaceId == nil { nextOffset = nil }
        photos = place.thumbnailUrl.map { [$0] } ?? []
        pendingPhotos = nextOffset == nil ? 0 : 1
    }

    func loadMorePhotos() async {
        guard let offset = nextOffset, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await repository.photos(
                placeId: place.id, offset: offset, limit: Self.page, maxWidth: Self.maxWidth
            )
            // Google may reorder its list between two pages; a photo seen once is shown once. The
            // place's own thumbnail only stood in for the first page.
            let shown = offset == 0 && !result.urls.isEmpty ? [] : photos
            photos = shown + result.urls.filter { !shown.contains($0) }
            let next = offset + Self.page
            total = min(result.total, Self.limit)
            nextOffset = next < total ? next : nil
            pendingPhotos = nextOffset == nil ? 0 : min(Self.page, total - next)
        } catch {
            // What is there stays; opening the place again asks once more.
            nextOffset = nil
            pendingPhotos = 0
        }
    }
}
