//
//  SourceCard.swift
//  Stashh
//

import SwiftUI

/// The post the place was found in; opens it.
struct SourceCard: View {
    let source: PlaceSource
    @Environment(\.openURL) private var openURL
    @Environment(\.analytics) private var analytics

    private var url: URL? { source.url.flatMap(URL.init(string:)) }

    private var title: String {
        [source.authorUsername?.asHandle, source.type.map { String(localized: $0.label) }]
            .compactMap(\.self).joined(separator: " · ")
    }

    var body: some View {
        Button(action: open) {
            GroupBox {
                HStack(spacing: Spacing.lg) {
                    PostCover(url: source.thumbnailUrl)
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(.placeSavedFrom).textStyle(.micro).foregroundStyle(AppColor.textSecondary)
                        Text(title).runsWithTheScreen().textStyle(.label).foregroundStyle(AppColor.textPrimary).lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    if url != nil {
                        Image(systemName: "arrow.up.forward")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(AppColor.textSecondary)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .buttonStyle(.pressable)
        .disabled(url == nil)
        .padding(.horizontal, Spacing.gutter)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text(.placeOpenPost))
    }

    private func open() {
        guard let url else { return }
        analytics.track(.sourcePostOpened)
        openURL(url)
    }
}
