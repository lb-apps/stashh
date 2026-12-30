//
//  PlaceSummary.swift
//  Stashh
//
//  The top of a place: its name, the facts, whether it is open, and the two things to do.
//

import MapKit
import SwiftUI

// MARK: - PlaceHeader

struct PlaceHeader: View {
    let place: Place

    @Environment(\.locale) private var locale
    @Environment(LocationStore.self) private var location

    var body: some View {
        let meta = PlaceMeta(place, origin: location.coordinate, locale: locale)
        VStack(alignment: .leading, spacing: Spacing.lg) {
            HStack(alignment: .center, spacing: Spacing.xl) {
                PlacePhoto(url: place.thumbnailUrl, category: place.categoryGroup, drawnSize: 84, glyphSize: 32)
                    .frame(width: 84, height: 84)
                    .clipShape(.rounded(Radius.cta))
                    .overlay(alignment: .bottomTrailing) {
                        CategorySticker(category: place.categoryGroup, width: 32).offset(x: 8, y: 8)
                    }
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    HStack(spacing: Spacing.xs) {
                        Text(place.categoryGroup.label).foregroundStyle(AppColor.textSecondary)
                        if place.visitedAt != nil {
                            Label { Text(.placeVisited) } icon: { Image(systemName: "checkmark") }
                                .labelIconToTitleSpacing(Spacing.xxs)
                                .foregroundStyle(AppColor.textOpen)
                                .transition(.scale(scale: Motion.enterScale).combined(with: .opacity))
                        }
                    }
                    .textStyle(.micro)
                    Text(place.name)
                        .textStyle(.title1.weight(.heavy))
                        .foregroundStyle(AppColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
            }
            if let address = place.shortFormattedAddress ?? place.address {
                Text(address)
                    .textStyle(.body)
                    .foregroundStyle(AppColor.textSecondary)
                    .textSelection(.enabled)
            }
            facts(meta)
        }
        .padding(.horizontal, Spacing.gutter)
        .animation(Motion.pop, value: place.visitedAt != nil)
    }

    @ViewBuilder private func facts(_ meta: PlaceMeta) -> some View {
        if meta.rating != nil || meta.price != nil || meta.distance != nil {
            HStack(spacing: Spacing.sm) {
                RatingLabel(meta: meta)
                if let price = meta.price {
                    if meta.rating != nil { MetaDot() }
                    Text(price)
                        .accessibilityLabel(Text(.placePriceLabel(place.priceLevel ?? 0)))
                }
                if let distance = meta.distance {
                    if meta.rating != nil || meta.price != nil { MetaDot() }
                    Text(distance)
                }
            }
            .textStyle(.numeralCaption)
            .foregroundStyle(AppColor.textSecondary)
        }
    }
}

// MARK: - PlaceStatus

/// The hanging sign: open until when, closed until when, or Google's word that it has shut.
struct PlaceStatus: View {
    let place: Place
    @Environment(\.locale) private var locale

    var body: some View {
        if let closure = place.closure {
            sign(false, closure == .permanently ? .placeClosedPermanently : .placeClosedTemporarily, nil)
        } else if let hours = OpeningHours(place) {
            TimelineView(.everyMinute) { context in
                switch hours.nextChange(at: context.date) {
                case .open(let until):
                    sign(true, .placeOpen, String(localized: until.map { .placeOpenUntil($0.formatted(locale: locale)) } ?? .placeOpenAllDay))
                case .closed(let opens, let sameDay):
                    let time = opens.formatted(locale: locale)
                    let detail: LocalizedStringResource = sameDay
                        ? .placeOpensAt(time)
                        : .placeOpensOn(TimePoint.weekdayName(opens.day, locale: locale), time)
                    sign(false, .placeClosed, String(localized: detail))
                }
            }
        }
    }

    private func sign(_ isOpen: Bool, _ title: LocalizedStringResource, _ detail: String?) -> some View {
        OpenSign(isOpen: isOpen, title: title, detail: detail)
            .frame(maxWidth: .infinity)
    }
}

// MARK: - PlaceActions

struct PlaceActions: View {
    let place: Place
    let onSave: () -> Void

    @Environment(\.analytics) private var analytics

    var body: some View {
        GlassEffectContainer(spacing: Spacing.md) {
            // Side by side, or stacked where the words need the width.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.md) { buttons }
                VStack(spacing: Spacing.md) { buttons }
            }
        }
        .controlSize(.extraLarge)
        .padding(.horizontal, Spacing.gutter)
    }

    @ViewBuilder private var buttons: some View {
        Button(action: openDirections) {
            Label { Text(.placeDirections) } icon: { Image(systemName: "arrow.triangle.turn.up.right.diamond.fill") }
                .textStyle(.label)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)

        Button(action: onSave) {
            Label { Text(.placeSaveToList) } icon: {
                Image(systemName: place.listIds.isEmpty ? "bookmark" : "bookmark.fill")
                    .contentTransition(.symbolEffect(.replace))
            }
            .textStyle(.label)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
    }

    /// Straight into Apple Maps' directions; a place without a location is looked up by its address.
    private func openDirections() {
        analytics.track(.directionsOpened)
        if let location = place.location {
            let item = MKMapItem(
                location: CLLocation(latitude: location.latitude, longitude: location.longitude), address: nil
            )
            item.name = place.name
            item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
        } else {
            let query = [place.name, place.address].compactMap(\.self).joined(separator: ", ")
            var link = URLComponents(string: "https://maps.apple.com/")
            link?.queryItems = [URLQueryItem(name: "q", value: query)]
            if let url = link?.url { UIApplication.shared.open(url) }
        }
    }
}
