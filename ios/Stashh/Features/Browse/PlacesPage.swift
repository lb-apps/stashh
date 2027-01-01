//
//  PlacesPage.swift
//  Stashh
//

import SwiftUI

/// A page of places two to a row, with the filters that would narrow them.
struct PlacesPage<Header: View>: View {
    let places: [Place]
    let entry: AnalyticsEvent.PlaceEntry
    var known: PlaceMeta.Known?
    var listId: String?
    @ViewBuilder let header: Header

    @State private var filters = GridFilters()
    /// The page's height between the bars.
    @State private var room: CGFloat = 0

    var body: some View {
        let now = Date.now
        let shown = filters.apply(to: places, now: now)
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                header
                if !places.isEmpty {
                    FilterBar(filters: $filters, options: GridFilters.Options(places: places, now: now), known: known)
                }
                if shown.isEmpty {
                    // Fills what the header leaves of the page, and so sits in the middle of it.
                    NoPlacesView(isFiltered: !places.isEmpty)
                        .frame(maxHeight: .infinity)
                } else {
                    PlaceGrid(places: shown, entry: entry, known: known, listId: listId)
                        .padding(.horizontal, Spacing.gutter)
                        .padding(.bottom, Spacing.section)
                }
            }
            .frame(minHeight: room, alignment: .top)
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { room = $0 }
        .animation(Motion.soft, value: shown.map(\.id))
        .sensoryFeedback(.selection, trigger: filters)
        .announces(filters.isActive ? shown.spokenCount : nil, on: filters)
        .pageBackground()
    }
}

extension PlacesPage where Header == EmptyView {
    init(places: [Place], entry: AnalyticsEvent.PlaceEntry, known: PlaceMeta.Known? = nil) {
        self.init(places: places, entry: entry, known: known) { EmptyView() }
    }
}
