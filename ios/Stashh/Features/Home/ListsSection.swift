//
//  ListsSection.swift
//  Stashh
//

import SwiftUI

/// Up to three lists as stacks, the way to the rest, and the button that starts a new one.
struct ListsSection: View {
    private static let limit = 3

    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        let lists = library.lists
        PageSection(title: .homeYourLists, onMore: lists.isEmpty ? nil : { router.showLists() }, isAmongLinks: true) {
            VStack(spacing: Spacing.xl) {
                ForEach(lists.prefix(Self.limit)) { list in
                    ListStackRow(list: list, places: library.index.places(inList: list.id)) {
                        router.open(list, entry: .home)
                    }
                }
                if lists.count > Self.limit {
                    MoreListsRow(action: router.showLists)
                }
                StarterButton(title: .homeCreateList, symbol: "plus") { router.sheet = .newList }
            }
            .animation(Motion.pop, value: lists.map(\.id))
        }
    }
}
