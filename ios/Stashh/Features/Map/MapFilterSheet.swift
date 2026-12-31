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
                        FilterSection(title: .filterList, isEdgeToEdge: true) { lists }
                    }
                    FilterSection(title: .filterVisit) {
                        Picker(selection: $filters.visit) {
                            ForEach(VisitFilter.allCases) { Text($0.label).tag($0) }
                        } label: { Text(.filterVisit) }
                        .pickerStyle(.segmented)
                        .controlSize(.large)
                    }
                    DistanceFilter(distance: $filters.distance)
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
            .safeAreaBar(edge: .bottom) { showButton }
        }
        .presentationDetents([.fraction(0.76), .large])
        .sensoryFeedback(.selection, trigger: filters)
    }

    private var lists: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Spacing.sm) {
                ForEach(library.lists) { list in
                    ListCoverButton(
                        list: list,
                        places: library.index.places(inList: list.id),
                        isSelected: filters.listId == list.id
                    ) {
                        filters.listId = filters.listId == list.id ? nil : list.id
                    }
                }
            }
            .padding(.vertical, Spacing.lg)
        }
        .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
        .scrollIndicators(.hidden)
        .padding(.vertical, -Spacing.lg)
    }

    private var showButton: some View {
        Button { dismiss() } label: {
            Text(hasMatches ? .filterShow : .filterNothingMatches)
                .textStyle(.label)
                .contentTransition(.opacity)
        }
        .buttonStyle(.glassProminent)
        .buttonSizing(.flexible)
        .controlSize(.extraLarge)
        .padding(.horizontal, Spacing.gutter)
        // A phone with a home button has no safe area below it.
        .padding(.bottom, Spacing.lg)
        .animation(Motion.pop, value: hasMatches)
    }
}

// MARK: - FilterSection

private struct FilterSection<Content: View>: View {
    let title: LocalizedStringResource
    var value: String?
    var isEdgeToEdge = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).textStyle(.headline).foregroundStyle(AppColor.textPrimary).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Spacing.sm)
                if let value {
                    Text(value)
                        .textStyle(.label)
                        .foregroundStyle(AppColor.accent)
                        .contentTransition(.numericText())
                        // The slider says it.
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, Spacing.gutter)
            content.padding(.horizontal, isEdgeToEdge ? 0 : Spacing.gutter)
        }
    }
}

// MARK: - DistanceFilter

/// How far from the person, on a slider that stops at round distances and ends at "any".
private struct DistanceFilter: View {
    @Binding var distance: Double?

    @Environment(LocationStore.self) private var location
    @Environment(\.locale) private var locale

    private static let stops = PlaceFilters.distances

    private var value: String {
        distance.map { PlaceMeta.format(meters: $0, locale: locale) } ?? String(localized: .filterAnyDistance)
    }

    /// The stop's position on the slider; one past the last is any distance.
    private var stop: Binding<Double> {
        Binding {
            Double(distance.flatMap(Self.stops.firstIndex) ?? Self.stops.count)
        } set: { position in
            let index = Int(position.rounded())
            distance = Self.stops.indices.contains(index) ? Self.stops[index] : nil
        }
    }

    var body: some View {
        FilterSection(title: .filterDistance, value: location.coordinate == nil ? nil : value) {
            if location.coordinate == nil {
                Text(.filterLocationOff).textStyle(.caption).foregroundStyle(AppColor.textSecondary)
            } else {
                Slider(value: stop, in: 0...Double(Self.stops.count), step: 1) { Text(.filterDistance) }
                    .accessibilityValue(Text(value))
            }
        }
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
