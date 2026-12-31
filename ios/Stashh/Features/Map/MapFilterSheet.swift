//
//  MapFilterSheet.swift
//  Stashh
//

import SwiftUI

/// Narrows the map by category, list, visits and distance. Every change shows on the map behind.
struct MapFilterSheet: View {
    @Binding var filters: PlaceFilters

    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(\.dismiss) private var dismiss

    private var hasMatches: Bool { !filters.apply(to: library.places, origin: location.coordinate).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.sectionLarge) {
                    FilterSection(title: .filterCategory, isEdgeToEdge: true) {
                        CategoryRail(categories: library.index.categories, selected: filters.category) { item in
                            filters.category = filters.category == item.category ? nil : item.category
                        }
                    }
                    if !library.lists.isEmpty {
                        FilterSection(title: .filterList, isEdgeToEdge: true) {
                            ListFilterRail(selected: $filters.listId)
                        }
                    }
                    FilterSection(title: .filterVisit) {
                        Picker(selection: $filters.visit) {
                            ForEach(VisitFilter.allCases) { Text($0.label).tag($0) }
                        } label: { Text(.filterVisit) }
                        .pickerStyle(.segmented)
                        .controlSize(.large)
                    }
                    DistanceFilter(filters: $filters)
                }
                .padding(.vertical, Spacing.lg)
                .animation(Motion.pop, value: filters)
            }
            .scrollBounceBehavior(.basedOnSize)
            .pageBackground()
            .navigationTitle(Text(.filterTitle))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(.filterClear) { filters = PlaceFilters() }.disabled(!filters.isActive)
                }
            }
            .safeAreaBar(edge: .bottom) { ShowPlacesButton(hasMatches: hasMatches) { dismiss() } }
        }
        .presentationDetents([.fraction(0.76), .large])
        .sensoryFeedback(.selection, trigger: filters)
    }
}
