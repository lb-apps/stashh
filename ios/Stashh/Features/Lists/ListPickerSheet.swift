//
//  ListPickerSheet.swift
//  Stashh
//

import SwiftUI

/// The lists a place is in and could be in, and a new one.
struct ListPickerSheet: View {
    let placeId: String

    @Environment(LibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var library = library
        NavigationStack {
            List {
                Group {
                    NavigationLink {
                        ListFormView(mode: .create(placeId: placeId), onDone: { dismiss() })
                    } label: {
                        Label(.listNew, systemImage: "plus")
                            .textStyle(.label)
                    }
                    ForEach(library.lists) { list in ListPickerRow(list: list, placeId: placeId) }
                }
                .listRowBackground(AppColor.surfaceCard)
            }
            .formBackground()
            .navigationTitle(Text(.listPickerTitle))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                CloseButton { dismiss() }
            }
        }
        .alert(for: $library.failure)
        .presentationDetents([.medium, .large])
        .sensoryFeedback(trigger: library.place(placeId)?.listIds.count ?? 0) { $1 > $0 ? .success : .impact(weight: .light) }
    }
}
