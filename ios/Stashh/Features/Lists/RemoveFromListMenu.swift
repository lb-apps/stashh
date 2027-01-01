//
//  RemoveFromListMenu.swift
//  Stashh
//

import SwiftUI

/// Touch and hold on a place in a list takes it out of that list. Without a list there is no menu.
struct RemoveFromListMenu: ViewModifier {
    let placeId: String
    let listId: String?

    @Environment(LibraryStore.self) private var library

    func body(content: Content) -> some View {
        content.contextMenu {
            if let listId {
                Button(.listRemovePlace, systemImage: "bookmark.slash") { remove(from: listId) }
            }
        }
    }

    private func remove(from listId: String) {
        Task { await library.remove(placeId, fromList: listId) }
    }
}
