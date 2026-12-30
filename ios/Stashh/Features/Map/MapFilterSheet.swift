//
//  MapFilterSheet.swift
//  Stashh
//

import SwiftUI

/// Narrows the map by list, category, visits and distance. Every change shows on the map behind.
struct MapFilterSheet: View {
    @Binding var filters: PlaceFilters

    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    private var matches: Int { filters.apply(to: library.places, origin: location.coordinate).count }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    if !library.lists.isEmpty {
                        Picker(selection: $filters.listId) {
                            Text(.filterAllLists).tag(String?.none)
                            ForEach(library.lists) { Text($0.title).tag(String?.some($0.id)) }
                        } label: { Text(.filterList) }
                    }
                    Picker(selection: $filters.category) {
                        Text(.filterEverything).tag(PlaceCategory?.none)
                        ForEach(library.index.categories) { Text($0.category.label).tag(PlaceCategory?.some($0.category)) }
                    } label: { Text(.filterCategory) }

                    Section {
                        Picker(selection: $filters.visit) {
                            ForEach(VisitFilter.allCases) { Text($0.label).tag($0) }
                        } label: { Text(.filterVisit) }
                        .pickerStyle(.segmented)
                    } header: { Text(.filterVisit) }

                    Section {
                        Picker(selection: $filters.distance) {
                            Text(.filterAnyDistance).tag(Double?.none)
                            ForEach(PlaceFilters.distances, id: \.self) { meters in
                                Text(verbatim: "< \(PlaceMeta.format(meters: meters, locale: locale))").tag(Double?.some(meters))
                            }
                        } label: { Text(.filterDistance) }
                        .pickerStyle(.segmented)
                        .disabled(location.coordinate == nil)
                    } header: { Text(.filterDistance) } footer: {
                        if location.coordinate == nil { Text(.filterLocationOff) }
                    }
                }
                .listRowBackground(AppColor.surfaceCard)
            }
            .formBackground()
            .navigationTitle(Text(.filterTitle))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(.filterClear) { filters = PlaceFilters() }.disabled(!filters.isActive)
                }
            }
            .safeAreaBar(edge: .bottom) {
                Button { dismiss() } label: {
                    Text(matches == 0 ? .filterNothingMatches : .filterShow(matches))
                        .textStyle(.label)
                        .contentTransition(.numericText())
                }
                .buttonStyle(.glassProminent)
                .buttonSizing(.flexible)
                .controlSize(.extraLarge)
                .padding(.horizontal, Spacing.gutter)
                // A phone with a home button has no safe area below it.
                .padding(.bottom, Spacing.lg)
                .animation(Motion.pop, value: matches)
            }
        }
        .presentationDetents([.fraction(0.64), .large])
        .sensoryFeedback(.selection, trigger: filters)
    }
}

extension VisitFilter {
    var label: LocalizedStringResource {
        switch self {
        case .all: .filterVisitAll
        case .toGo: .filterVisitToGo
        case .been: .filterVisitBeen
        }
    }
}
