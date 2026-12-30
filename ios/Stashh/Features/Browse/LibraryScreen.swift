//
//  LibraryScreen.swift
//  Stashh
//

import SwiftUI

/// "My places": every list, and the library by neighbourhood and category.
struct LibraryScreen: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        let index = library.index
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.huge) {
                PageSection(title: .homeYourLists) {
                    VStack(spacing: Spacing.xl) {
                        ForEach(library.lists) { list in
                            ListStackRow(list: list, places: index.places(inList: list.id)) { router.open(list, entry: .library) }
                        }
                        StarterButton(title: .homeCreateList, symbol: "plus") { router.sheet = .newList }
                    }
                }

                PageSection(title: .libraryByCategory) {
                    CategoryGrid(categories: index.categories) { router.open($0, entry: .library) }
                }

                if !index.neighbourhoods.isEmpty {
                    PageSection(title: .libraryByNeighbourhood, onMore: { router.push(.areas) }, isEdgeToEdge: true) {
                        AreaRail(areas: index.neighbourhoods) { router.open($0, entry: .library) }
                    }
                }
            }
            .padding(.vertical, Spacing.lg)
        }
        .refreshable { await library.refresh(isAsked: true) }
        .navigationTitle(Text(.libraryTitle))
        .toolbarTitleDisplayMode(.large)
        .pageBackground()
    }
}

// MARK: - CategoryGrid

/// Categories as glass buttons, two to a row.
struct CategoryGrid: View {
    let categories: [CategoryCount]
    let onPick: (CategoryCount) -> Void

    var body: some View {
        GlassEffectContainer(spacing: 0) {
            LazyVGrid(columns: [GridItem(spacing: Spacing.rowGap), GridItem()], spacing: Spacing.rowGap) {
                ForEach(categories) { item in
                    Button { onPick(item) } label: {
                        HStack(spacing: Spacing.lg) {
                            CategoryOrb(category: item.category)
                            Text(item.category.label).textStyle(.label).foregroundStyle(AppColor.textPrimary).lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, Spacing.xs)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.roundedRectangle(radius: Radius.card))
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                }
            }
        }
    }
}
