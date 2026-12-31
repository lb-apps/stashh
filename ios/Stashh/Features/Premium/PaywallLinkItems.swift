//
//  PaywallLinkItems.swift
//  Stashh
//

import SwiftUI

struct PaywallLinkItems: View {
    let restore: () -> Void

    var body: some View {
        Group {
            Link(destination: LegalPage.terms) { Text(.premiumTerms).modifier(LinkArea()) }
            Link(destination: LegalPage.privacy) { Text(.premiumPrivacy).modifier(LinkArea()) }
            Button(action: restore) { Text(.premiumRestore).modifier(LinkArea()) }
        }
        .lineLimit(1)
    }
}

/// As tall as a finger needs, though the words are small.
private struct LinkArea: ViewModifier {
    func body(content: Content) -> some View {
        content.frame(minHeight: Spacing.hitMin).contentShape(.rect)
    }
}
