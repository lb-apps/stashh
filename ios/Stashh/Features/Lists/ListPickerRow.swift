//
//  ListPickerRow.swift
//  Stashh
//

import SwiftUI

/// A list to file the place into, ticked once it is in.
struct ListPickerRow: View {
    let list: PlaceList
    let placeId: String

    @Environment(LibraryStore.self) private var library

    private var isIn: Bool { library.place(placeId)?.listIds.contains(list.id) ?? false }

    private var category: PlaceCategory {
        list.coverCategory ?? library.index.places(inList: list.id).first?.categoryGroup ?? .other
    }

    var body: some View {
        Button(action: add) {
            HStack(spacing: Spacing.lg) {
                CategoryOrb(category: category, size: 40)
                Text(list.title).textStyle(.label).foregroundStyle(AppColor.textPrimary)
                Spacer(minLength: 0)
                Image(systemName: isIn ? "checkmark.circle.fill" : "plus.circle")
                    .font(.title2)
                    .foregroundStyle(isIn ? AppColor.accent : AppColor.textTertiary)
                    .contentTransition(.symbolEffect(.replace))
                    .accessibilityHidden(true)
            }
        }
        .disabled(isIn)
        .animation(Motion.pop, value: isIn)
        .accessibilityElement(children: .combine)
        .accessibilityHint(isIn ? Text(.listInList) : Text(.listPickerTitle))
    }

    private func add() {
        Task { await library.add(placeId, toList: list.id) }
    }
}
