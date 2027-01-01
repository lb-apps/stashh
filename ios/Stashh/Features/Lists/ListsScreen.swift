//
//  ListsScreen.swift
//  Stashh
//

import SwiftUI

/// The Lists tab: every list, and the button that starts a new one.
struct ListsScreen: View {
    @Environment(Router.self) private var router

    var body: some View {
        ListsContent()
            .navigationTitle(Text(.tabLists))
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(.homeCreateList, systemImage: "plus", action: createList)
                }
            }
            .pageBackground()
    }

    private func createList() {
        router.sheet = .newList
    }
}
