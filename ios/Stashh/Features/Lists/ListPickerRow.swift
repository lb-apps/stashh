//
//  ListPickerRow.swift
//  Stashh
//

import SwiftUI

/// A list to file the place into, ticked while it is in; a tap on a ticked one takes it out.
struct ListPickerRow: View {
    let list: PlaceList
    let placeId: String

    @Environment(LibraryStore.self) private var library
    /// One change at a time, so taking out never overtakes putting in.
    @State private var isSaving = false

    private var isIn: Bool { library.place(placeId)?.listIds.contains(list.id) ?? false }

    private var category: PlaceCategory {
        list.coverCategory ?? library.index.places(inList: list.id).first?.categoryGroup ?? .other
    }

    var body: some View {
        Button(action: toggle) {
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
        .disabled(isSaving)
        .animation(Motion.pop, value: isIn)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isIn ? .isSelected : [])
        .accessibilityHint(isIn ? Text(.listRemovePlace) : Text(.listPickerTitle))
    }

    private func toggle() {
        isSaving = true
        Task {
            if isIn {
                await library.remove(placeId, fromList: list.id)
            } else {
                await library.add(placeId, toList: list.id)
            }
            isSaving = false
        }
    }
}
