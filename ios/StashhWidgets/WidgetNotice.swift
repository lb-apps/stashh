//
//  WidgetNotice.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

/// Why there is nothing to show, and what to do about it.
struct WidgetNotice: View {
    let symbol: String
    let text: LocalizedStringResource

    @Environment(\.widgetContentMargins) private var margins
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .accessoryRectangular {
            Text(text).font(.caption).frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Image(systemName: symbol)
                    .font(.title2.bold())
                    .foregroundStyle(AppColor.accent)
                    .widgetAccentable()
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                Text(text)
                    .textStyle(.caption.weight(.semibold))
                    .foregroundStyle(AppColor.textPrimary)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(margins)
        }
    }
}
