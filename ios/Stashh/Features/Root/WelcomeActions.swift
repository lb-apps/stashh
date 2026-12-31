//
//  WelcomeActions.swift
//  Stashh
//

import SwiftUI

/// The two ways in: ask for the link in the DM, or paste it.
struct WelcomeActions: View {
    let signIn: SignInModel

    @Environment(\.openURL) private var openURL
    @Environment(\.analytics) private var analytics

    private var pasteHint: LocalizedStringResource {
        switch signIn.failure {
        case .notALink: .authNotALink
        case .offline: .authOffline
        case .other: .errorGeneric
        case .invalidLink, nil: .authPasteHint
        }
    }

    var body: some View {
        if signIn.isSigningIn {
            ProgressView()
                .controlSize(.large)
                .tint(AppColor.textOnAccent)
                .frame(maxWidth: .infinity, minHeight: Spacing.giant)
                .padding(.vertical, Spacing.sectionLarge)
                .accessibilityLabel(Text(.authSigningIn))
        } else {
            VStack(spacing: Spacing.xl) {
                Button(action: openInstagram) {
                    Text(.libraryMessageUs)
                        .textStyle(.label)
                        .foregroundStyle(AppColor.accent)
                }
                .accessibilityAddTraits(.isLink)
                .buttonStyle(.glassProminent)
                .buttonSizing(.flexible)
                .tint(AppColor.white)
                .controlSize(.extraLarge)

                Text(pasteHint)
                    .textStyle(.caption)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.sm)

                PasteButton(payloadType: PastedText.self, onPaste: paste)
                    .buttonBorderShape(.capsule)
                    .tint(AppColor.cobalt700)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, Spacing.sectionLarge)
        }
    }

    private func openInstagram() {
        analytics.track(.instagramCTAClicked(surface: signIn.failure == .invalidLink ? .invalidLink : .signedOut))
        openURL(Instagram.directMessage)
    }

    private func paste(_ items: [PastedText]) {
        guard let text = items.first?.text else { return }
        Task { await signIn.paste(text) }
    }
}
