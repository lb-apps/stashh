//
//  PlaceSections.swift
//  Stashh
//
//  What is known about a place: photos, hours, the video's tips, where it was found.
//

import SwiftUI

// MARK: - PhotoStrip

/// A tap opens the gallery on that photo.
struct PhotoStrip: View {
    let place: Place
    let model: PlaceViewModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isGalleryOpen = false
    /// The gallery's photo, and the strip's leading one.
    @State private var galleryPhoto: String?
    @State private var leadingPhoto: String?

    static let leadWidth: CGFloat = 280
    private static let height: CGFloat = 200
    private static let width: CGFloat = 180

    var body: some View {
        if !model.photos.isEmpty || model.pendingPhotos > 0 {
            ScrollView(.horizontal) {
                LazyHStack(spacing: Spacing.md) {
                    ForEach(Array(model.photos.enumerated()), id: \.element) { position, url in
                        Button { openGallery(at: url) } label: {
                            PlacePhoto(url: url, category: place.categoryGroup, drawnSize: Self.leadWidth)
                                .frame(width: position == 0 ? Self.leadWidth : Self.width, height: Self.height)
                                .clipShape(.rounded(Radius.cta))
                                .zoomSource(zoomId(url), radius: Radius.cta)
                        }
                        .buttonStyle(.pressable)
                        // The photo itself is hidden as decoration, and a button hides with its label.
                        .accessibilityElement()
                        .accessibilityAddTraits([.isButton, .isImage])
                        .accessibilityLabel(Text(.placePhotoNumber(position + 1, model.photoCount)))
                        .accessibilityAction { openGallery(at: url) }
                        .scrollTransition(.interactive, axis: .horizontal) { [reduceMotion] content, phase in
                            content.scaleEffect(phase.isIdentity || reduceMotion ? 1 : 0.95)
                        }
                    }
                    if model.pendingPhotos > 0 {
                        // Coming into view is what asks for the next ones.
                        ForEach(0..<model.pendingPhotos, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: Radius.cta)
                                .fill(AppColor.fill)
                                .frame(width: Self.width, height: Self.height)
                        }
                        .onAppear { Task { await model.loadMorePhotos() } }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $leadingPhoto, anchor: .leading)
            .contentMargins(.horizontal, Spacing.gutter, for: .scrollContent)
            .scrollIndicators(.hidden)
            .frame(height: Self.height)
            .animation(Motion.fade, value: model.photos)
            .fullScreenCover(isPresented: $isGalleryOpen) {
                PhotoGallery(place: place, model: model, current: $galleryPhoto)
                    .zooms(from: galleryPhoto.map(zoomId))
            }
            .onChange(of: galleryPhoto) { _, photo in
                if isGalleryOpen { leadingPhoto = photo }
            }
        }
    }

    private func zoomId(_ url: String) -> String { "photo.\(place.id).\(url)" }

    private func openGallery(at url: String) {
        galleryPhoto = url
        isGalleryOpen = true
    }
}

// MARK: - HoursSection

/// Today's hours; the week under them.
struct HoursSection: View {
    let place: Place
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @State private var isExpanded = false

    var body: some View {
        if place.closure != .permanently, let hours = OpeningHours(place) {
            let today = hours.today(at: .now)
            DisclosureGroup(isExpanded: $isExpanded.animation(Motion.soft)) {
                VStack(spacing: Spacing.sm) {
                    ForEach(OpeningHours.weekdays(startingOn: calendar.firstWeekday), id: \.self) { day in
                        row(Text(TimePoint.weekdayName(day, locale: locale)), hours.hours(on: day), isToday: day == today)
                    }
                }
                .padding(.top, Spacing.lg)
            } label: {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(.placeHours).textStyle(.headline).foregroundStyle(AppColor.textPrimary)
                    if !isExpanded {
                        HStack(spacing: Spacing.xs) {
                            Text(.placeToday)
                            Text(text(hours.hours(on: today)))
                        }
                        .textStyle(.body)
                        .foregroundStyle(AppColor.textSecondary)
                        .transition(.opacity)
                    }
                }
            }
            .tint(AppColor.textSecondary)
            .padding(Spacing.xl)
            .background(AppColor.surfaceSunken, in: .rounded(Radius.card))
            .padding(.horizontal, Spacing.gutter)
        }
    }

    private func row(_ name: Text, _ day: OpeningHours.Day, isToday: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            name
            Spacer()
            Text(text(day)).multilineTextAlignment(.trailing).monospacedDigit()
        }
        .textStyle(.body.weight(isToday ? .bold : .regular))
        .foregroundStyle(isToday ? AppColor.textPrimary : AppColor.textSecondary)
        .accessibilityElement(children: .combine)
    }

    private func text(_ day: OpeningHours.Day) -> String {
        switch day {
        case .closed: String(localized: .placeClosed)
        case .allDay: String(localized: .placeOpenAllDayLong)
        case .ranges(let ranges):
            ranges.map { "\($0.open.formatted(locale: locale)) – \($0.close.formatted(locale: locale))" }.joined(separator: "\n")
        }
    }
}

// MARK: - TipsSection

/// What the video said to order, do or know.
struct TipsSection: View {
    let tips: [VenueRecommendation]

    var body: some View {
        if !tips.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                Text(.placeFromTheVideo)
                    .textStyle(.headline)
                    .foregroundStyle(AppColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    ForEach(tips, id: \.self) { tip in
                        HStack(alignment: .top, spacing: Spacing.lg) {
                            Image(systemName: tip.kind.symbol)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(AppColor.accent)
                                .frame(width: Spacing.section)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: Spacing.hairline) {
                                Text(tip.kind.label).textStyle(.micro).foregroundStyle(AppColor.cobalt700)
                                Text(tip.summary).textStyle(.body).foregroundStyle(AppColor.textPrimary)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.xl)
                .background(AppColor.cobalt50, in: .rounded(Radius.card))
            }
            .padding(.horizontal, Spacing.gutter)
        }
    }
}

private extension RecommendationKind {
    var symbol: String {
        switch self {
        case .dish: "fork.knife"
        case .drink: "cup.and.saucer.fill"
        case .cocktail: "wineglass.fill"
        case .dessert: "birthday.cake.fill"
        case .activity: "figure.walk"
        case .ordering: "list.bullet.clipboard.fill"
        case .timing: "clock.fill"
        case .general: "lightbulb.fill"
        }
    }

    var label: LocalizedStringResource {
        switch self {
        case .dish: .placeTipDish
        case .drink: .placeTipDrink
        case .cocktail: .placeTipCocktail
        case .dessert: .placeTipDessert
        case .activity: .placeTipActivity
        case .ordering: .placeTipOrdering
        case .timing: .placeTipTiming
        case .general: .placeTipGeneral
        }
    }
}

// MARK: - SourceCard

/// The post the place was found in; opens it.
struct SourceCard: View {
    let source: PlaceSource
    let category: PlaceCategory
    @Environment(\.openURL) private var openURL
    @Environment(\.analytics) private var analytics

    private var url: URL? { source.url.flatMap(URL.init(string:)) }

    private var title: String {
        [source.authorUsername.map { "@\($0)" }, source.type.map { String(localized: $0.label) }]
            .compactMap(\.self).joined(separator: " · ")
    }

    var body: some View {
        Button(action: open) {
            HStack(spacing: Spacing.lg) {
                PlacePhoto(url: source.thumbnailUrl, category: category, drawnSize: 72, glyphSize: 22)
                    .frame(width: 54, height: 72)
                    .clipShape(.rounded(Radius.sm))
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(.placeSavedFrom).textStyle(.micro).foregroundStyle(AppColor.textSecondary)
                    Text(title).textStyle(.label).foregroundStyle(AppColor.textPrimary).lineLimit(2)
                }
                Spacer(minLength: 0)
                if url != nil {
                    Image(systemName: "arrow.up.right")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(AppColor.textSecondary)
                        .accessibilityHidden(true)
                }
            }
            .padding(Spacing.lg)
            .background(AppColor.surfaceSunken, in: .rounded(Radius.card))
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

extension SourceType {
    var label: LocalizedStringResource {
        switch self {
        case .reel: .placeSourceReel
        case .post: .placeSourcePost
        case .story: .placeSourceStory
        case .tiktok: .placeSourceTiktok
        }
    }
}
