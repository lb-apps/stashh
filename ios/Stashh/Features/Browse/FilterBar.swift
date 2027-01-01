//
//  FilterBar.swift
//  Stashh
//

import SwiftUI

/// A page's filters as a row of native menus. Glass, as the system draws its controls; one that
/// is set turns cobalt and says its value.
struct FilterBar: View {
    @Binding var filters: GridFilters
    let options: GridFilters.Options
    /// The page is about one category or one neighbourhood: that filter has nothing to choose.
    var known: PlaceMeta.Known?

    @Environment(\.locale) private var locale

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.sm) {
                if options.openNow {
                    Button(action: toggleOpenNow) {
                        FilterChipLabel(title: Text(.filterOpenNow), symbol: .openNow, isOn: filters.openNow, hasMenu: false)
                    }
                        .filterChip(isOn: filters.openNow)
                        .accessibilityAddTraits(filters.openNow ? .isSelected : [])
                }
                if known != .category, !options.categories.isEmpty {
                    FilterMenu(title: .filterCategory, symbol: .category, options: options.categories, chosen: $filters.categories) {
                        String(localized: $0.label)
                    }
                }
                if known != .area, !options.districts.isEmpty {
                    FilterMenu(title: .filterDistrict, symbol: .district, options: options.districts, chosen: $filters.districts) { $0 }
                }
                if !options.prices.isEmpty {
                    FilterMenu(title: .filterPrice, symbol: .price, options: options.prices, chosen: $filters.prices) {
                        PlaceMeta.price($0) ?? ""
                    } spokenName: {
                        String(localized: .placePriceLabel($0))
                    }
                }
                if options.rating {
                    Menu {
                        Picker(selection: $filters.minRating) {
                            Text(.filterAnyRating).tag(Double?.none)
                            ForEach(GridFilters.ratingFloors, id: \.self) { Text(floor($0)).tag(Double?.some($0)) }
                        } label: { Text(.filterRating) }
                    } label: {
                        FilterChipLabel(
                            title: filters.minRating.map { Text(floor($0)) } ?? Text(.filterRating),
                            symbol: .rating,
                            isOn: filters.minRating != nil
                        )
                    }
                    .filterChip(isOn: filters.minRating != nil)
                }
                if options.visit {
                    Menu {
                        Picker(selection: $filters.visit) {
                            ForEach(VisitFilter.allCases) { Text($0.label).tag($0) }
                        } label: { Text(.filterVisit) }
                    } label: {
                        FilterChipLabel(
                            title: Text(filters.visit == .all ? .filterVisit : filters.visit.label),
                            symbol: .visit,
                            isOn: filters.visit != .all
                        )
                    }
                    .filterChip(isOn: filters.visit != .all)
                }
            }
            .padding(.vertical, Spacing.xs)
        }
        .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
        .scrollIndicators(.hidden)
        .animation(Motion.pop, value: filters)
    }

    private func toggleOpenNow() {
        filters.openNow.toggle()
    }

    private func floor(_ rating: Double) -> String {
        rating.formatted(.number.precision(.fractionLength(0...1)).locale(locale)) + "+"
    }
}
