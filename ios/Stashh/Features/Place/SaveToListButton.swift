//
//  SaveToListButton.swift
//  Stashh
//

import SwiftUI

struct SaveToListButton: View {
    let isSaved: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(.placeSaveToList, systemImage: isSaved ? "bookmark.fill" : "bookmark")
                .contentTransition(.symbolEffect(.replace))
                .textStyle(.label)
                .singleLine()
        }
        .buttonStyle(.glass)
    }
}
