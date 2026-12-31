//
//  WelcomeMessage.swift
//  Stashh
//

import SwiftUI

/// What to do to get in, or what went wrong with the link.
struct WelcomeMessage: View {
    let signIn: SignInModel

    private var title: LocalizedStringResource {
        if signIn.isSigningIn { return .authSigningIn }
        return signIn.failure == .invalidLink ? .authLinkInvalidTitle : .authTitle
    }

    private var subtitle: LocalizedStringResource {
        signIn.failure == .invalidLink ? .authLinkInvalidBody : .authBody
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Text(title).textStyle(.display1).accessibilityAddTraits(.isHeader)
            if !signIn.isSigningIn {
                Text(subtitle).textStyle(.bodyLarge).transition(.opacity)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .contentTransition(.opacity)
    }
}
