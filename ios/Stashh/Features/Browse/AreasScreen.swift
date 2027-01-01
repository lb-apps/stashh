//
//  AreasScreen.swift
//  Stashh
//

import SwiftUI

/// Every neighbourhood with a saved place, to look through by country or by name.
struct AreasScreen: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var query = ""
    @State private var countries: Set<String> = []

    var body: some View {
        let all = library.index.neighbourhoods
        let choices = all.countries()
        // A country whose last place was just deleted no longer narrows anything.
        let areas = all.matching(query, in: countries.intersection(choices), countryName: countryName)
        ScrollView {
            LazyVGrid(columns: .pair(spacing: Spacing.rowGap, at: typeSize), spacing: Spacing.rowGap) {
                ForEach(areas) { area in
                    AreaTile(area: area) { router.open(area, entry: .areas) }
                }
            }
            .padding(.horizontal, Spacing.gutter)
            .padding(.vertical, Spacing.lg)
        }
        // Over the page, not in it: centred in what the keyboard and the bars leave.
        .overlay {
            if areas.isEmpty, !query.isEmpty { ContentUnavailableView.search(text: query) }
        }
        .safeAreaBar(edge: .top) {
            if choices.count > 1 {
                FilterMenu(title: .filterCountry, symbol: .country, options: choices, chosen: $countries, name: countryName)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Spacing.gutter)
                    .padding(.top, Spacing.xs)
            }
        }
        .animation(Motion.soft, value: areas)
        .announces(areas.isEmpty ? String(localized: .filterNothingMatches) : nil, on: areas)
        .navigationTitle(Text(.homeNeighbourhoods))
        .toolbarTitleDisplayMode(.large)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(.areasSearchPrompt))
        .autocorrectionDisabled()
        .scrollDismissesKeyboard(.immediately)
        .pageBackground()
    }

    private func countryName(_ stored: String) -> String {
        CountryName.localized(stored, in: locale)
    }
}
