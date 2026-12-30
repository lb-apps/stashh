//
//  LibraryScreen.swift
//  Stashh
//

import SwiftUI

/// "My places": the totals, every list, and the library by neighbourhood and category.
struct LibraryScreen: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        let index = library.index
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.huge) {
                Scoreboard(places: index.newest.count, lists: library.lists.count, neighbourhoods: index.neighbourhoods.count)
                    .padding(.horizontal, Spacing.gutter)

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

// MARK: - Scoreboard

/// One big total, two smaller figures stacked beside it, counting up as they arrive.
private struct Scoreboard: View {
    let places: Int
    let lists: Int
    let neighbourhoods: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasCounted = false

    var body: some View {
        HStack(alignment: .bottom, spacing: Spacing.section) {
            figure(places, .libraryPlacesSaved, style: .numeralHero)
            VStack(alignment: .leading, spacing: Spacing.lg) {
                figure(lists, .libraryLists, style: .numeralTitle)
                figure(neighbourhoods, .libraryNeighbourhoods, style: .numeralTitle)
            }
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : Motion.soft.delay(0.15)) { hasCounted = true }
        }
    }

    private func figure(_ value: Int, _ label: LocalizedStringResource, style: TextStyle) -> some View {
        // The hero's line is shorter than its digits, so its label needs the room the digits take.
        VStack(alignment: .leading, spacing: style == .numeralHero ? Spacing.lg : Spacing.xxs) {
            Text(hasCounted || reduceMotion ? value : 0, format: .number)
                .textStyle(style)
                .foregroundStyle(AppColor.textPrimary)
                .contentTransition(.numericText(value: Double(value)))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(label).textStyle(.micro).foregroundStyle(AppColor.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - CategoryGrid

/// Categories as glass buttons, two to a row: the orb, the count and the name.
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
                            VStack(alignment: .leading, spacing: 0) {
                                Text(item.count, format: .number).textStyle(.numeral).foregroundStyle(AppColor.textPrimary)
                                Text(item.category.label).textStyle(.caption).foregroundStyle(AppColor.textSecondary)
                            }
                            .lineLimit(1)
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
