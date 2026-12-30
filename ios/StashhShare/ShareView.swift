//
//  ShareView.swift
//  StashhShare
//

import SwiftUI

/// The sheet over the app the person is still in: it says the link was taken and goes. The system
/// gives every share extension a full sheet, so it is one brand moment rather than a small card.
struct ShareView: View {
    /// Long enough to read one line.
    private static let farewell = Duration.seconds(1.8)

    let model: ShareModel
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    var body: some View {
        ViewThatFits(in: .vertical) {
            content.frame(maxHeight: .infinity)
            ScrollView { content }
        }
        .foregroundStyle(AppColor.textOnAccent)
        .frame(maxWidth: .infinity)
        .background(AppGradient.cobalt, ignoresSafeAreaEdges: .all)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.pop), value: model.phase)
        .sensoryFeedback(trigger: model.phase) { _, phase in
            switch phase {
            case .sending: nil
            case .sent: .success
            case .failed: .error
            }
        }
        .task(id: model.phase) {
            guard model.phase == .sent, !isVoiceOverOn else { return }
            try? await Task.sleep(for: Self.farewell)
            if !Task.isCancelled { onFinish() }
        }
        .accessibilityAction(.escape, onFinish)
    }

    private var content: some View {
        VStack(spacing: Spacing.sectionLarge) {
            PhaseMark(phase: model.phase)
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
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(AppColor.white)
                .controlSize(.extraLarge)
                .transition(.opacity)
            }
        }
        .padding(Spacing.sectionLarge)
    }

    private var needsClosing: Bool {
        switch model.phase {
        case .sending: false
        case .sent: isVoiceOverOn
        case .failed: true
        }
    }

    private var title: LocalizedStringResource {
        switch model.phase {
        case .sending: .shareSending
        case .sent: .shareSentTitle
        case .failed(.notAPost): .shareNotAPostTitle
        case .failed(.signedOut): .shareSignedOutTitle
        case .failed(.quota): .shareQuotaTitle
        case .failed(.offline), .failed(.other): .shareFailedTitle
        }
    }

    private var message: LocalizedStringResource? {
        switch model.phase {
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

/// The moment's mark: a paper plane that becomes a tick, or what is in the way.
private struct PhaseMark: View {
    private static let size: CGFloat = 132

    let phase: ShareModel.Phase

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: Self.size * 0.42, weight: .bold))
            .foregroundStyle(AppColor.accent)
            .contentTransition(.symbolEffect(.replace))
            .frame(width: Self.size, height: Self.size)
            .background { Circle().fill(AppColor.white.glossy()).elevation(.cardLarge) }
            .accessibilityHidden(true)
    }

    private var symbol: String {
        switch phase {
        case .sending: "paperplane.fill"
        case .sent: "checkmark"
        case .failed(.quota): "hourglass"
        case .failed(.signedOut): "person.fill"
        case .failed(.offline): "wifi.slash"
        case .failed: "exclamationmark"
        }
    }
}
