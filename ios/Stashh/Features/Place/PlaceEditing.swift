//
//  PlaceEditing.swift
//  Stashh
//
//  What the person says about a place: the note, been there, and taking it off the map.
//

import SwiftUI

// MARK: - NoteField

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
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Text(.placeYourNote).textStyle(.headline).foregroundStyle(AppColor.textPrimary)
            TextField(
                text: $draft, prompt: Text(.placeNotePlaceholder).foregroundStyle(AppColor.textSecondary), axis: .vertical
            ) { Text(.placeYourNote) }
                .textStyle(.body)
                .lineLimit(3...)
                .focused($isFocused)
                .padding(Spacing.xl)
                .background(AppColor.surfaceSunken, in: .rounded(Radius.card))
                .accessibilityLabel(Text(.placeYourNote))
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

// MARK: - VisitToggle

struct VisitToggle: View {
    let place: Place
    @Environment(LibraryStore.self) private var library

    var body: some View {
        Toggle(isOn: Binding { place.visitedAt != nil } set: { visited in
            Task { await library.setVisited(place.id, visited) }
        }) {
            VStack(alignment: .leading, spacing: Spacing.hairline) {
                Text(.placeBeenThere).textStyle(.headline).foregroundStyle(AppColor.textPrimary)
                Group {
                    if let date = place.visitedAt {
                        Text(.placeVisitedOn(date.formatted(date: .long, time: .omitted)))
                    } else {
                        Text(.placeToGo)
                    }
                }
                .textStyle(.caption)
                .foregroundStyle(AppColor.textSecondary)
                .contentTransition(.opacity)
            }
        }
        .tint(AppColor.accent)
        .padding(Spacing.xl)
        .background(AppColor.surfaceSunken, in: .rounded(Radius.card))
        .padding(.horizontal, Spacing.gutter)
        .animation(Motion.fade, value: place.visitedAt)
        .sensoryFeedback(trigger: place.visitedAt != nil) { _, visited in visited ? .success : .selection }
    }
}

// MARK: - RemoveButton

struct RemoveButton: View {
    let place: Place
    @Environment(LibraryStore.self) private var library
    @State private var isConfirming = false

    var body: some View {
        Button(role: .destructive) { isConfirming = true } label: {
            // On the label itself: the destructive role would paint over a tint.
            Text(.placeRemove).textStyle(.label).foregroundStyle(AppColor.textDanger).frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderless)
        .controlSize(.large)
        .padding(.horizontal, Spacing.gutter)
        .confirmationDialog(Text(.placeRemoveTitle(place.name)), isPresented: $isConfirming, titleVisibility: .visible) {
            Button(.placeRemoveConfirm, role: .destructive) {
                Task { await library.remove(place.id) }
            }
        } message: {
            Text(.placeRemoveBody)
        }
    }
}
