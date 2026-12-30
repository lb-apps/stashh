//
//  PlacesPage.swift
//  Stashh
//

import SwiftUI

/// A page of places two to a row, with the filters that would narrow them.
struct PlacesPage<Header: View>: View {
    let places: [Place]
    let surface: String
    let entry: AnalyticsEvent.PlaceEntry
    var known: PlaceMeta.Known?
    /// What the page says when it has no places at all.
    var emptyMessage: LocalizedStringResource = .filterNoMatch
    @ViewBuilder let header: Header

    @State private var filters = GridFilters()

    var body: some View {
        let now = Date.now
        let shown = filters.apply(to: places, now: now)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.xl) {
                header
                if !places.isEmpty {
                    FilterBar(filters: $filters, options: GridFilters.Options(places: places, now: now), known: known)
                    Text(.commonPlaces(shown.count))
                        .textStyle(.caption)
                        .foregroundStyle(AppColor.textSecondary)
                        .contentTransition(.numericText())
                        .padding(.horizontal, Spacing.gutter)
                }
                if shown.isEmpty {
                    Text(places.isEmpty ? emptyMessage : .filterNoMatch)
                        .textStyle(.body)
                        .foregroundStyle(AppColor.textSecondary)
                        .padding(.horizontal, Spacing.gutter)
                        .padding(.vertical, Spacing.section)
                } else {
                    PlaceGrid(places: shown, surface: surface, entry: entry, known: known)
                        .padding(.horizontal, Spacing.gutter)
                }
            }
            .padding(.bottom, Spacing.section)
        }
        .animation(Motion.soft, value: shown.map(\.id))
        .sensoryFeedback(.selection, trigger: filters)
        .pageBackground()
    }
}

extension PlacesPage where Header == EmptyView {
    init(places: [Place], surface: String, entry: AnalyticsEvent.PlaceEntry, known: PlaceMeta.Known? = nil) {
        self.init(places: places, surface: surface, entry: entry, known: known) { EmptyView() }
    }
}
