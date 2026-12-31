//
//  WelcomeView.swift
//  Stashh
//

import SwiftUI

/// Signed out: where the link that opens the map comes from, and where to paste it.
struct WelcomeView: View {
    let signIn: SignInModel
    var body: some View {
        ViewThatFits(in: .vertical) {
            VStack(alignment: .leading, spacing: 0) {
                StickerCloud().frame(maxWidth: .infinity, minHeight: Self.cloudHeight, maxHeight: .infinity)
                WelcomeMessage(signIn: signIn)
                WelcomeActions(signIn: signIn)
            }
            .padding(Spacing.section)
            // The largest text sizes: the words and buttons matter more than the art.
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    WelcomeMessage(signIn: signIn)
                    WelcomeActions(signIn: signIn)
                }
                .padding(Spacing.section)
            }
        }
        .foregroundStyle(AppColor.textOnAccent)
        .background(AppGradient.cobalt, ignoresSafeAreaEdges: .all)
        .preferredColorScheme(.dark)
        .animation(Motion.pop, value: signIn.isSigningIn)
        .animation(Motion.pop, value: signIn.failure)
        .sensoryFeedback(.error, trigger: signIn.failure) { $1 != nil }
    }

    private static let cloudHeight: CGFloat = 200
}
