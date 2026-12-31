//
//  HomeView.swift
//  Stashh
//

import SwiftUI

/// The Places tab: newest saves, near you, your lists, categories and neighbourhoods.
struct HomeView: View {
    @Environment(AccountStore.self) private var account
    @Environment(AnalysisStore.self) private var analyses
    @Environment(Router.self) private var router

    var body: some View {
        HomeContent()
            .animation(Motion.soft, value: analyses.running.map(\.id))
            .animation(Motion.soft, value: analyses.failures)
            .sensoryFeedback(.success, trigger: analyses.landings)
            .navigationTitle(Text(.tabDiscover))
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { router.sheet = .profile } label: { ProfileButtonLabel() }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(.profileTitle))
                }
                // A photo is the button; glass around it would be a frame.
                .sharedBackgroundVisibility(account.me?.photoUrl == nil ? .automatic : .hidden)
            }
            .pageBackground()
    }
}
