//
//  WidgetPlaceViews.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

// MARK: - WidgetPhoto

/// A place's photo, or its category's art. On a tinted or clear home screen photos keep their
/// colours and the art becomes a pale tile, since the system flattens every colour to one.
struct WidgetPhoto: View {
    let place: WidgetPlace

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        Color.clear
            .overlay {
                if let photo = place.photo {
                    Image(uiImage: photo)
                        .resizable()
                        .widgetAccentedRenderingMode(.fullColor)
                        .scaledToFill()
                } else if renderingMode == .fullColor {
                    Rectangle().fill(AppGradient.category(place.category))
                    CategoryGlyph(category: place.category, size: 34).opacity(0.7)
                } else {
                    Rectangle().fill(AppColor.white.opacity(0.18))
                    CategoryGlyph(category: place.category, size: 34)
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

/// The category's sticker, where colours are drawn as they are.
struct WidgetSticker: View {
    let place: WidgetPlace
    var width: CGFloat = 24

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        // Without a photo the art behind it already carries the glyph.
        if renderingMode == .fullColor, place.photo != nil {
            CategorySticker(category: place.category, width: width)
        }
    }
}

// MARK: - WidgetCaption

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

// MARK: - PlaceRowOfTiles

/// Three places side by side; each opens its own.
struct PlaceRowOfTiles: View {
    let places: [WidgetPlace]

    @Environment(\.widgetContentMargins) private var margins

    var body: some View {
        HStack(spacing: Spacing.lg) {
            ForEach(places) { place in
                if let url = place.url {
                    Link(destination: url) { tile(place) }
                }
            }
            // One or two places keep the size they have among three.
            ForEach(places.count..<max(places.count, WidgetFamily.systemMedium.placeCount), id: \.self) { _ in
                Color.clear
            }
        }
        .padding(margins)
    }

    private func tile(_ place: WidgetPlace) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            WidgetPhoto(place: place)
                .clipShape(.rounded(Radius.button))
                .overlay(alignment: .bottomLeading) { WidgetSticker(place: place).padding(Spacing.xs) }
            WidgetCaption(place: place)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - WidgetNotice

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
                    .font(.title2.weight(.bold))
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

extension View {
    /// What both widgets share: the white card, and text that grows but never past what fits.
    func widgetCard() -> some View {
        dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .containerBackground(AppColor.surfaceCard, for: .widget)
    }
}
