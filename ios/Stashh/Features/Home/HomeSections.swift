//
//  HomeSections.swift
//  Stashh
//

import SwiftUI

struct HomeSections: View {
    /// Newest saves on home; the section's title opens the rest.
    private static let savedLimit = 6
    private static let areaLimit = 5

    @Environment(LibraryStore.self) private var library
    @Environment(AnalysisStore.self) private var analyses
    @Environment(Router.self) private var router

    var body: some View {
        let index = library.index
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.huge) {
                if !analyses.isEmpty { AnalysisCards() }

                PageSection(title: .homeSavedSpots, onMore: { router.push(.recent) }) {
                    PlaceGrid(places: Array(index.newest.prefix(Self.savedLimit)), entry: .home)
                }

                NearYouSection()

                ListsSection()

                PageSection(title: .homeTypes, isEdgeToEdge: true, isAmongLinks: true) {
                    CategoryRail(categories: index.categories) { router.open($0, entry: .home) }
                }

                if !index.neighbourhoods.isEmpty {
                    PageSection(title: .homeNeighbourhoods, onMore: { router.push(.areas) }, isEdgeToEdge: true) {
                        AreaRail(areas: Array(index.neighbourhoods.prefix(Self.areaLimit))) { router.open($0, entry: .home) }
                    }
                }
            }
            .padding(.vertical, Spacing.xl)
        }
        .refreshable { await library.refresh(isAsked: true) }
        .animation(Motion.soft, value: index.newest.map(\.id))
    }
}
