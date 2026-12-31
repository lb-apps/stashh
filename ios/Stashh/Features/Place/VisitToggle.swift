//
//  VisitToggle.swift
//  Stashh
//

import SwiftUI

struct VisitToggle: View {
    let place: Place

    @Environment(LibraryStore.self) private var library
    @State private var hasVisited: Bool

    init(place: Place) {
        self.place = place
        _hasVisited = State(initialValue: place.visitedAt != nil)
    }

    var body: some View {
        GroupBox {
            Toggle(isOn: $hasVisited) {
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
        }
        .padding(.horizontal, Spacing.gutter)
        .onChange(of: hasVisited) { save() }
        // Changed elsewhere, or taken back because it could not be saved.
        .onChange(of: place.visitedAt != nil) { _, isVisited in hasVisited = isVisited }
        .animation(Motion.fade, value: place.visitedAt)
        .sensoryFeedback(trigger: place.visitedAt != nil) { _, visited in visited ? .success : .selection }
    }

    private func save() {
        guard hasVisited != (place.visitedAt != nil) else { return }
        Task { await library.setVisited(place.id, hasVisited) }
    }
}
