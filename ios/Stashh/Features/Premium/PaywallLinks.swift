//
//  PaywallLinks.swift
//  Stashh
//

import SwiftUI

/// Terms, privacy and restore: on one line, or under each other where they do not fit.
struct PaywallLinks: View {
    let restore: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.xl) { PaywallLinkItems(restore: restore) }
            VStack(spacing: 0) { PaywallLinkItems(restore: restore) }
        }
        .underline()
        .buttonStyle(.plain)
    }
}
