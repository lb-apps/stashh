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
            ShareContent(phase: model.phase, onFinish: onFinish).frame(maxHeight: .infinity)
            ScrollView { ShareContent(phase: model.phase, onFinish: onFinish) }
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
}
