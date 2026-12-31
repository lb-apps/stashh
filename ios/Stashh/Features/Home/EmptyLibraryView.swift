//
//  EmptyLibraryView.swift
//  Stashh
//

import SwiftUI

/// Nothing saved yet: how the first place gets here.
struct EmptyLibraryView: View {
    var body: some View {
        ContentUnavailableView {
            VStack(spacing: Spacing.section) {
                StickerPile()
                Text(.libraryEmptyTitle).textStyle(.title2).foregroundStyle(AppColor.textPrimary)
            }
        } description: {
            Text(.libraryEmptyBody).textStyle(.body).foregroundStyle(AppColor.textSecondary)
        } actions: {
            Link(destination: Instagram.directMessage) {
                Text(.libraryMessageUs).textStyle(.label)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.extraLarge)
        }
    }
}
