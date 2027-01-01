//
//  PageSection.swift
//  Stashh
//

import SwiftUI

/// A titled part of a page. With `onMore`, the whole header opens the rest.
struct PageSection<Content: View>: View {
    let title: LocalizedStringResource
    var onMore: (() -> Void)?
    /// Content that runs to the screen's edges sets its own margins.
    var isEdgeToEdge = false
    /// On a page where other titles open the rest, one that does not is as tall as they are, so every title
    /// has the same room under it.
    var isAmongLinks = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            SectionHeader(title: title, onMore: onMore)
                .frame(minHeight: isAmongLinks ? Spacing.hitMin : nil)
                .padding(.horizontal, Spacing.gutter)
            content.padding(.horizontal, isEdgeToEdge ? 0 : Spacing.gutter)
        }
    }
}
