//
//  SectionHeader.swift
//  Stashh
//

import SwiftUI

/// A section's title; with `onMore`, a button that opens the rest.
struct SectionHeader: View {
    let title: LocalizedStringResource
    let onMore: (() -> Void)?

    var body: some View {
        if let onMore {
            Button(action: onMore) { SectionHeadline(title: title, showsChevron: true).contentShape(.rect) }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isHeader)
        } else {
            SectionHeadline(title: title, showsChevron: false).accessibilityAddTraits(.isHeader)
        }
    }
}
