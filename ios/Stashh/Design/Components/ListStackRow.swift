//
//  ListStackRow.swift
//  Stashh
//

import SwiftUI

/// A list as a pile of its places: the newest one's photo on top, two cards fanned out behind it.
struct ListStackRow: View {
    let list: PlaceList
    /// Newest first.
    let places: [Place]
    let action: () -> Void

    /// As many as the line holds, which is why there are no more than it could.
    private var names: String { places.prefix(4).map(\.name).joined(separator: ", ") }

    var body: some View {
        StackRow(action: action) {
            ListCover(list: list, places: places)
        } text: {
            Text(list.title)
                .textStyle(.label)
                .foregroundStyle(AppColor.textPrimary)
            (places.isEmpty ? Text(.homeEmptyList) : Text(names))
                .textStyle(.caption)
                .foregroundStyle(AppColor.textSecondary)
        }
    }
}
