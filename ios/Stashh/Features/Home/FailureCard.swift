//
//  FailureCard.swift
//  Stashh
//

import SwiftUI

struct FailureCard: View {
    let failure: AnalysisStore.Failure
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Text(failure.reason.message)
                .textStyle(.body)
                .foregroundStyle(AppColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(.commonClose, systemImage: "xmark", action: onClose)
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
        }
        .padding(.leading, Spacing.xl)
        .padding(.vertical, Spacing.lg)
        .padding(.trailing, Spacing.lg)
        .background { RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(AppColor.surfaceCard).elevation(.card) }
    }
}
