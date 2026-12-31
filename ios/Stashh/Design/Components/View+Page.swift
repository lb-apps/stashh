//
//  View+Page.swift
//  Stashh
//

import SwiftUI

extension View {
    /// The page every scrolling screen sits on. It runs under the keyboard too, whose rounded
    /// corners would otherwise show the window.
    func pageBackground() -> some View {
        background { AppColor.surfacePage.ignoresSafeArea() }
    }

    /// Native forms and lists on the app's page, starting where its other screens do.
    func formBackground() -> some View {
        scrollContentBackground(.hidden)
            .contentMargins(.top, Spacing.lg, for: .scrollContent)
            .pageBackground()
    }
}
