//
//  ListsContent.swift
//  Stashh
//

import SwiftUI

/// The lists, or what is there instead of them.
struct ListsContent: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        switch library.phase {
        case .loading:
            HomeSkeleton()
        case .failed(let isOffline):
            LibraryUnavailableView(isOffline: isOffline)
        case .ready where library.lists.isEmpty:
            ContentUnavailableView {
                Label(.listsEmpty, systemImage: "square.stack.fill")
            } actions: {
                Button(action: createList) { Text(.homeCreateList).textStyle(.label) }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
            }
        case .ready:
            ScrollView {
                LazyVStack(spacing: Spacing.xl) {
                    ForEach(library.lists) { list in
                        ListStackRow(list: list, places: library.index.places(inList: list.id)) {
                            router.open(list, entry: .lists)
                        }
                    }
                }
                .padding(.horizontal, Spacing.gutter)
                .padding(.vertical, Spacing.xl)
            }
            .refreshable { await library.refresh(isAsked: true) }
            .animation(Motion.pop, value: library.lists.map(\.id))
        }
    }

    private func createList() {
        router.sheet = .newList
    }
}
