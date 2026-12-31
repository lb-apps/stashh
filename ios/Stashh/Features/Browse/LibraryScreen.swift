//
//  LibraryScreen.swift
//  Stashh
//

import SwiftUI

/// "My places": every list, and the library by neighbourhood and category.
struct LibraryScreen: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        let index = library.index
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.huge) {
                PageSection(title: .homeYourLists) {
                    VStack(spacing: Spacing.xl) {
                        ForEach(library.lists) { list in
                            ListStackRow(list: list, places: index.places(inList: list.id)) { router.open(list, entry: .library) }
                        }
                        StarterButton(title: .homeCreateList, symbol: "plus") { router.sheet = .newList }
                    }
                }

                PageSection(title: .libraryByCategory) {
                    CategoryGrid(categories: index.categories) { router.open($0, entry: .library) }
                }

                if !index.neighbourhoods.isEmpty {
                    PageSection(title: .libraryByNeighbourhood, onMore: { router.push(.areas) }, isEdgeToEdge: true) {
                        AreaRail(areas: index.neighbourhoods) { router.open($0, entry: .library) }
                    }
                }
            }
            .padding(.vertical, Spacing.lg)
        }
        .refreshable { await library.refresh(isAsked: true) }
        .navigationTitle(Text(.libraryTitle))
        .toolbarTitleDisplayMode(.large)
        .pageBackground()
    }
}
