//
//  ListScreen.swift
//  Stashh
//

import SwiftUI

struct ListScreen: View {
    let listId: String
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router

    var body: some View {
        let list = library.list(listId)
        let places = library.index.places(inList: listId)
        PlacesPage(places: places, entry: .list, listId: listId, emptyMessage: .listEmpty) {
            if let description = list?.description, !description.isEmpty {
                Text(description)
                    .textStyle(.body)
                    .foregroundStyle(AppColor.textSecondary)
                    .padding(.horizontal, Spacing.gutter)
            }
        }
        .navigationTitle(Text(list?.title ?? ""))
        .toolbarTitleDisplayMode(.large)
        .toolbar {
            ShowOnMapButton(places: places, filters: PlaceFilters(listId: listId))
            ToolbarItem(placement: .topBarTrailing) {
                Button(.listEdit, systemImage: "pencil") { router.sheet = .editList(listId) }
            }
        }
    }
}
