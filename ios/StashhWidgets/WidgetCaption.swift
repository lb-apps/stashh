//
//  WidgetCaption.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

struct WidgetCaption: View {
    let place: WidgetPlace

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(place.name)
                .textStyle(.caption.weight(.semibold))
                .foregroundStyle(AppColor.textPrimary)
            if let detail = place.detail {
                Text(detail)
                    .textStyle(.numeralCaption.weight(.medium))
                    .foregroundStyle(AppColor.textSecondary)
            }
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
