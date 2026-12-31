//
//  AreasScreen.swift
//  Stashh
//

import SwiftUI

struct AreasScreen: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(spacing: Spacing.rowGap), GridItem()], spacing: Spacing.rowGap) {
                ForEach(library.index.neighbourhoods) { area in
                    AreaTile(area: area) { router.open(area, entry: .areas) }
                }
            }
            .padding(.horizontal, Spacing.gutter)
            .padding(.vertical, Spacing.lg)
        }
        .navigationTitle(Text(.homeNeighbourhoods))
        .toolbarTitleDisplayMode(.large)
        .pageBackground()
    }
}
