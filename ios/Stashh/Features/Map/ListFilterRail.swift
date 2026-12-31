//
//  ListFilterRail.swift
//  Stashh
//

import SwiftUI

/// The person's lists side by side, one switched on at most.
struct ListFilterRail: View {
    @Binding var selected: String?

    @Environment(LibraryStore.self) private var library

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: Spacing.sm) {
                ForEach(library.lists) { list in
                    ListCoverButton(
                        list: list,
                        places: library.index.places(inList: list.id),
                        isSelected: selected == list.id
                    ) { toggle(list) }
                }
            }
            .padding(.vertical, Spacing.lg)
        }
        .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
        .scrollIndicators(.hidden)
        .padding(.vertical, -Spacing.lg)
    }

    private func toggle(_ list: PlaceList) {
        selected = selected == list.id ? nil : list.id
    }
}
