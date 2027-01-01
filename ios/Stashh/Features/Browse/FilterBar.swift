//
//  FilterBar.swift
//  Stashh
//

import SwiftUI

/// A page's filters as a row of native menus. Glass, as the system draws its controls; one that
/// is set takes the colour of a selection and says its value.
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
                        FilterChipLabel(title: Text(.filterOpenNow), symbol: .openNow, hasMenu: false, isOn: filters.openNow)
                    }
                        .filterChip(isOn: filters.openNow)
                        .accessibilityAddTraits(filters.openNow ? .isSelected : [])
                }
                if known != .category, !options.categories.isEmpty {
                    FilterMenu(title: .filterCategory, symbol: .category, options: options.categories, chosen: $filters.categories) {
                        String(localized: $0.label)
                    } symbolName: { $0.symbol }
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
                            Label(.filterAnyRating, systemImage: "star").tag(Double?.none)
                            ForEach(GridFilters.ratingFloors, id: \.self) { rating in
                                Label(floor(rating), systemImage: "star.fill").tag(Double?.some(rating))
                            }
                        } label: { Text(.filterRating) }
                        .menuSymbols()
                    } label: {
                        FilterChipLabel(
                            title: filters.minRating.map { Text(floor($0)) } ?? Text(.filterRating),
                            symbol: .rating
                        )
                    }
                    .filterChip(isOn: filters.minRating != nil)
                }
                if options.visit {
                    Menu {
                        Picker(selection: $filters.visit) {
                            ForEach(VisitFilter.allCases) { visit in
                                Label(visit.label, systemImage: visit.symbol).tag(visit)
                            }
                        } label: { Text(.filterVisit) }
                        .menuSymbols()
                    } label: {
                        FilterChipLabel(
                            title: Text(filters.visit == .all ? .filterVisit : filters.visit.label),
                            symbol: .visit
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
