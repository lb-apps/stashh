//
//  ShareContent.swift
//  StashhShare
//

import SwiftUI

/// Where the shared link is, in one sign and a line or two.
struct ShareContent: View {
    let phase: ShareModel.Phase
    let onFinish: () -> Void

    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    var body: some View {
        VStack(spacing: Spacing.sectionLarge) {
            PhaseMark(phase: phase)
            VStack(spacing: Spacing.lg) {
                Text(title).textStyle(.display2)
                if let message {
                    Text(message).textStyle(.body).transition(.opacity)
                }
            }
            .multilineTextAlignment(.center)
            .contentTransition(.opacity)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            if needsClosing {
                Button(action: onFinish) {
                    Text(.commonDone)
                        .textStyle(.label)
                        .foregroundStyle(AppColor.accent)
                }
                .buttonStyle(.glassProminent)
                .buttonSizing(.flexible)
                .tint(AppColor.white)
                .controlSize(.extraLarge)
                .transition(.opacity)
            }
        }
        .padding(Spacing.sectionLarge)
    }

    private var needsClosing: Bool {
        switch phase {
        case .sending: false
        case .sent: isVoiceOverOn
        case .failed: true
        }
    }

    private var title: LocalizedStringResource {
        switch phase {
        case .sending: .shareSending
        case .sent: .shareSentTitle
        case .failed(.notAPost): .shareNotAPostTitle
        case .failed(.signedOut): .shareSignedOutTitle
        case .failed(.quota): .shareQuotaTitle
        case .failed(.offline), .failed(.other): .shareFailedTitle
        }
    }

    private var message: LocalizedStringResource? {
        switch phase {
        case .sending: nil
        case .sent: .shareSentBody
        case .failed(.notAPost): .shareNotAPostBody
        case .failed(.signedOut): .shareSignedOutBody
        case .failed(.quota(let nextFreeAt?)): .shareQuotaNext(nextFreeAt.formatted(.relative(presentation: .named)))
        case .failed(.quota(nil)): .shareQuotaTomorrow
        case .failed(.offline): .authOffline
        case .failed(.other): .errorGeneric
        }
    }
}
