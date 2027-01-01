//
//  MoreListsRow.swift
//  Stashh
//

import SwiftUI

/// The way to the lists past the ones shown: a small blank stack.
struct MoreListsRow: View {
    let action: () -> Void

    var body: some View {
        StackRow(action: action) {
            FannedCards(back: 38, fan: 13, radius: 11) {
                Image(systemName: "ellipsis")
                    .font(.body.bold())
                    .foregroundStyle(AppColor.textPrimary)
                    .frame(width: 42, height: 42)
                    .background(AppColor.fill, in: .rounded(Radius.sm))
            } left: {
                AppColor.fill
            } right: {
                AppColor.fillStrong
            }
        } text: {
            Text(.homeSeeAll)
                .textStyle(.label)
                .foregroundStyle(AppColor.textSecondary)
        }
    }
}
