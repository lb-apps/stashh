//
//  ScrollingBanner.swift
//  Stashh
//

import SwiftUI

/// The banner drawn over the page, moving with it as if it were in it. Pulled down, it stretches.
struct ScrollingBanner: View {
    let category: PlaceCategory
    let scroll: PageScroll

    var body: some View {
        if scroll.offset < CategoryBanner.height {
            CategoryBanner(category: category, stretch: max(0, -scroll.offset))
                .offset(y: -max(0, scroll.offset))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}
