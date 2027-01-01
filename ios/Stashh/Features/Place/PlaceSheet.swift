//
//  PlaceSheet.swift
//  Stashh
//

import SwiftUI

/// A saved place. It closes by itself when the place leaves the library.
struct PlaceSheet: View {
    let placeId: String
    /// Over the map the pins stay in reach while the sheet is halfway.
    let isOverMap: Bool

    @Environment(AppState.self) private var appState
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var router = router
        Group {
            if let place = library.place(placeId) {
                PlaceDetail(place: place, repository: appState.placesRepository)
                    // The next place starts afresh, or it would show this one's photos and take its note.
                    .id(placeId)
            } else {
                Color.clear.onAppear { dismiss() }
            }
        }
        .onAppear(perform: router.placeAppeared)
        .presentationDetents([.medium, .large], selection: $router.placeDetent)
        .presentationDragIndicator(.visible)
        .presentationBackgroundInteraction(isOverMap ? .enabled(upThrough: .medium) : .disabled)
    }
}
