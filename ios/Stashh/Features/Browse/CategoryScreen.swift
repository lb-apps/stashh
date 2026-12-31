//
//  CategoryScreen.swift
//  Stashh
//

import SwiftUI

/// A category: a banner in its colour, running under the bar, and its places below.
struct CategoryScreen: View {
    let category: PlaceCategory
    @Environment(LibraryStore.self) private var library
    @State private var isBannerGone = false
    @State private var scroll = PageScroll()

    var body: some View {
        let places = library.index.places(in: category)
        PlacesPage(places: places, entry: .category, known: .category) {
            // The banner's place in the page; it is drawn over the page, below.
            Color.clear
                .frame(height: CategoryBanner.height)
                .onScrollVisibilityChange(threshold: 0.35) { isBannerGone = !$0 }
                .accessibilityElement()
                .accessibilityLabel(Text(category.label))
                .accessibilityAddTraits(.isHeader)
        }
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { scroll.offset = $1 }
        // Over the bar's veil, not under it: the system turns the status bar light only while it draws the
        // veil (iOS 27), so the veil stays and the banner covers it.
        .overlay(alignment: .top) { ScrollingBanner(category: category, scroll: scroll) }
        .ignoresSafeArea(edges: .top)
        .toolbar {
            // The banner's name moves up into the bar once the banner is scrolled away.
            ToolbarItem(placement: .principal) {
                Text(category.label)
                    .textStyle(.label)
                    .foregroundStyle(AppColor.textPrimary)
                    .opacity(isBannerGone ? 1 : 0)
                    .accessibilityHidden(!isBannerGone)
            }
            ShowOnMapButton(places: places, filters: PlaceFilters(category: category), tint: isBannerGone ? AppColor.accent : AppColor.textOnAccent)
        }
        .toolbarColorScheme(isBannerGone ? .light : .dark, for: .navigationBar)
        .animation(Motion.fade, value: isBannerGone)
    }
}
