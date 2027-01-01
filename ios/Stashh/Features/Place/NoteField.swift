//
//  NoteField.swift
//  Stashh
//

import SwiftUI

/// The person's own note. It saves itself: after a pause, when the field loses focus and when the
/// place closes.
struct NoteField: View {
    let place: Place

    @Environment(LibraryStore.self) private var library
    @FocusState private var isFocused: Bool
    @State private var draft: String

    private static let pause = Duration.milliseconds(600)
    private static let limit = 5_000

    init(place: Place) {
        self.place = place
        _draft = State(initialValue: place.notes ?? "")
    }

    var body: some View {
        GroupBox {
            TextField(
                text: $draft, prompt: Text(.placeNotePlaceholder).foregroundStyle(AppColor.textSecondary), axis: .vertical
            ) { Text(.placeYourNote) }
                .textStyle(.body)
                .lineLimit(3...)
                .focused($isFocused)
                .accessibilityLabel(Text(.placeYourNote))
        } label: {
            Text(.placeYourNote)
                .textStyle(.headline)
                .foregroundStyle(AppColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, Spacing.gutter)
        .onChange(of: draft) { _, text in
            if text.count > Self.limit { draft = String(text.prefix(Self.limit)) }
        }
        .task(id: draft) {
            guard (try? await Task.sleep(for: Self.pause)) != nil else { return }
            save()
        }
        .onChange(of: isFocused) { _, focused in if !focused { save() } }
        .onDisappear(perform: save)
    }

    private func save() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        // The place may have been removed while its sheet closed.
        guard let saved = library.place(place.id), text != (saved.notes ?? "") else { return }
        Task { await library.setNote(place.id, text) }
    }
}
