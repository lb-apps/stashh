//
//  ListPickerSheet.swift
//  Stashh
//

import SwiftUI

/// Files a place into a list, or into a new one.
struct ListPickerSheet: View {
    let placeId: String

    @Environment(LibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Group {
                    NavigationLink {
                        ListFormView(mode: .create(placeId: placeId), onDone: { dismiss() })
                    } label: {
                        Label { Text(.listNew) } icon: { Image(systemName: "plus").foregroundStyle(AppColor.accent) }
                            .textStyle(.label)
                    }
                    ForEach(library.lists) { list in row(list) }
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
        .presentationDetents([.medium, .large])
        .sensoryFeedback(.success, trigger: library.place(placeId)?.listIds.count ?? 0) { $1 > $0 }
    }

    private func row(_ list: PlaceList) -> some View {
        let isIn = library.place(placeId)?.listIds.contains(list.id) ?? false
        return Button {
            Task { await library.add(placeId, toList: list.id) }
        } label: {
            HStack(spacing: Spacing.lg) {
                CategoryOrb(
                    category: list.coverCategory ?? library.index.places(inList: list.id).first?.categoryGroup ?? .other,
                    size: 40
                )
                VStack(alignment: .leading, spacing: Spacing.hairline) {
                    Text(list.title).textStyle(.label).foregroundStyle(AppColor.textPrimary)
                    Text(.commonPlaces(list.placeCount))
                        .textStyle(.caption)
                        .foregroundStyle(AppColor.textSecondary)
                        .contentTransition(.numericText())
                }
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
}
