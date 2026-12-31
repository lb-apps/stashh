//
//  RecentScreen.swift
//  Stashh
//

import SwiftUI

struct RecentScreen: View {
    @Environment(LibraryStore.self) private var library

    var body: some View {
        PlacesPage(places: library.places, entry: .recent)
            .refreshable { await library.refresh(isAsked: true) }
            .navigationTitle(Text(.homeSavedSpots))
            .toolbarTitleDisplayMode(.large)
    }
}
