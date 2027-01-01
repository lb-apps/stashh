//
//  ScanRow.swift
//  Stashh
//

import SwiftUI

struct ScanRow: View {
    let scan: RecognitionSummary

    var body: some View {
        HStack(spacing: Spacing.xl) {
            PostCover(url: scan.sourceThumbnailUrl)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(title)
                    .runsWithTheScreen()
                    .textStyle(scan.placeCount > 0 ? .label : .body)
                    .foregroundStyle(scan.placeCount > 0 ? AppColor.textPrimary : AppColor.textSecondary)
                    .lineLimit(scan.placeCount > 0 ? 2 : nil)
                Text(byline).runsWithTheScreen().textStyle(.caption).foregroundStyle(AppColor.textSecondary).singleLine()
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        if !scan.status.isSettled { return String(localized: scan.stageTitle) }
        if scan.placeCount == 0 { return String(localized: scan.emptyReason.message) }
        let names = (scan.places ?? []).compactMap(\.name)
        return names.isEmpty ? scan.author ?? "" : names.formatted(.list(type: .and))
    }

    private var byline: String {
        [scan.author, scan.createdAt.formatted(.relative(presentation: .named))].compactMap(\.self).joined(separator: " · ")
    }
}
