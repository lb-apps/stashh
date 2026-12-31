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
                    Button { filters.openNow.toggle() } label: { chip(Text(.filterOpenNow), hasMenu: false) }
                        .chipStyle(isOn: filters.openNow)
                        .accessibilityAddTraits(filters.openNow ? .isSelected : [])
                }
                if known != .category, !options.categories.isEmpty {
                    Menu {
                        ForEach(options.categories) { category in
                            Toggle(isOn: contains(category, in: \.categories)) { Text(category.label) }
                        }
                        clearButton(when: !filters.categories.isEmpty) { filters.categories = [] }
                    } label: {
                        let names = options.categories.filter(filters.categories.contains).map { String(localized: $0.label) }
                        chip(summary(names) ?? Text(.filterCategory))
                    }
                    .menuActionDismissBehavior(.disabled)
                    .chipStyle(isOn: !filters.categories.isEmpty)
                }
                if known != .area, !options.districts.isEmpty {
                    Menu {
                        ForEach(options.districts, id: \.self) { district in
                            Toggle(isOn: contains(district, in: \.districts)) { Text(district) }
                        }
                        clearButton(when: !filters.districts.isEmpty) { filters.districts = [] }
                    } label: {
                        chip(summary(options.districts.filter(filters.districts.contains)) ?? Text(.filterDistrict))
                    }
                    .menuActionDismissBehavior(.disabled)
                    .chipStyle(isOn: !filters.districts.isEmpty)
                }
                if !options.prices.isEmpty {
                    Menu {
                        ForEach(options.prices, id: \.self) { level in
                            Toggle(isOn: contains(level, in: \.prices)) {
                                Text(PlaceMeta.price(level) ?? "").accessibilityLabel(Text(.placePriceLabel(level)))
                            }
                        }
                        clearButton(when: !filters.prices.isEmpty) { filters.prices = [] }
                    } label: {
                        chip(summary(filters.prices.sorted().compactMap(PlaceMeta.price)) ?? Text(.filterPrice))
                    }
                    .menuActionDismissBehavior(.disabled)
                    .chipStyle(isOn: !filters.prices.isEmpty)
                }
                if options.rating {
                    Menu {
                        Picker(selection: $filters.minRating) {
                            Text(.filterAnyRating).tag(Double?.none)
                            ForEach(GridFilters.ratingFloors, id: \.self) { Text(floor($0)).tag(Double?.some($0)) }
                        } label: { Text(.filterRating) }
                    } label: {
                        chip(filters.minRating.map { Text(floor($0)) } ?? Text(.filterRating))
                    }
                    .chipStyle(isOn: filters.minRating != nil)
                }
                if options.visit {
                    Menu {
                        Picker(selection: $filters.visit) {
                            ForEach(VisitFilter.allCases) { Text($0.label).tag($0) }
                        } label: { Text(.filterVisit) }
                    } label: {
                        chip(Text(filters.visit == .all ? .filterVisit : filters.visit.label))
                    }
                    .chipStyle(isOn: filters.visit != .all)
                }
            }
            .padding(.vertical, Spacing.xs)
        }
        .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
        .scrollIndicators(.hidden)
        .animation(Motion.pop, value: filters)
    }

    // MARK: Parts

    private func chip(_ title: Text, hasMenu: Bool = true) -> some View {
        HStack(spacing: Spacing.xs) {
            title.textStyle(.caption.weight(.semibold)).lineLimit(1)
            if hasMenu {
                Image(systemName: "chevron.down").font(.caption2.weight(.bold)).accessibilityHidden(true)
            }
        }
        .frame(minHeight: Spacing.section)
    }

    /// The first value, and how many more.
    private func summary(_ values: [String]) -> Text? {
        guard let first = values.first else { return nil }
        return Text(verbatim: values.count > 1 ? "\(first) +\(values.count - 1)" : first)
    }

    private func floor(_ rating: Double) -> String {
        rating.formatted(.number.precision(.fractionLength(0...1)).locale(locale)) + "+"
    }

    @ViewBuilder private func clearButton(when isSet: Bool, _ clear: @escaping () -> Void) -> some View {
        if isSet {
            Divider()
            Button(.filterClear, systemImage: "xmark", action: clear)
        }
    }

    private func contains<Value: Hashable>(_ value: Value, in set: WritableKeyPath<GridFilters, Set<Value>>) -> Binding<Bool> {
        Binding {
            filters[keyPath: set].contains(value)
        } set: { isOn in
            if isOn { filters[keyPath: set].insert(value) } else { filters[keyPath: set].remove(value) }
        }
    }
}

private extension View {
    /// The system's glass, cobalt once set. One style for both, so a menu stays open while its
    /// filter turns on.
    func chipStyle(isOn: Bool) -> some View {
        buttonStyle(.glass(isOn ? .regular.tint(AppColor.accent) : .regular))
            .buttonBorderShape(.capsule)
            .foregroundStyle(isOn ? AppColor.textOnAccent : AppColor.textPrimary)
    }
}
