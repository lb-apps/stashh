//
//  RemoveButton.swift
//  Stashh
//

import SwiftUI

struct RemoveButton: View {
    let place: Place
    @Environment(LibraryStore.self) private var library
    @State private var isConfirming = false

    var body: some View {
        Button(role: .destructive) { isConfirming = true } label: {
            // On the label itself: the destructive role would paint over a tint.
            Text(.placeRemove).textStyle(.label).foregroundStyle(AppColor.textDanger)
        }
        .buttonStyle(.glass)
        .buttonSizing(.flexible)
        .controlSize(.extraLarge)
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
