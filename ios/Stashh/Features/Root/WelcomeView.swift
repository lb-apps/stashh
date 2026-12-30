//
//  WelcomeView.swift
//  Stashh
//

import SwiftUI

/// Signed out: where the link that opens the map comes from.
struct WelcomeView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            Spacer()
            Text(.authTitle).textStyle(.display1)
            Text(.authBody).textStyle(.bodyLarge)
            Link(destination: Instagram.directMessage) {
                Text(.libraryMessageUs).textStyle(.label).frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            .controlSize(.extraLarge)
            .padding(.top, Spacing.xl)
        }
        .foregroundStyle(AppColor.textOnAccent)
        .padding(.horizontal, Spacing.section)
        .padding(.bottom, Spacing.section)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(AppGradient.cobalt, ignoresSafeAreaEdges: .all)
    }
}

/// Stashh on Instagram.
enum Instagram {
    static let directMessage = URL(string: "https://ig.me/m/stashh.me")!
    static let profile = URL(string: "https://www.instagram.com/stashh.me")!
}
