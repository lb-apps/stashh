//
//  RootView.swift
//  Stashh
//

import SwiftUI

/// The welcome screen or the app, by whether someone is signed in.
struct RootView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            switch appState.authManager.state {
            case .unknown:
                // The launch screen's colour: nothing flashes while the Keychain is read.
                AppColor.surfacePage.ignoresSafeArea()
            case .signedOut:
                WelcomeView(signIn: appState.signIn).transition(.opacity)
            case .signedIn:
                MainTabView().transition(.opacity)
            }
        }
        .animation(Motion.fade, value: appState.authManager.state)
        .onAppear(perform: appState.start)
        .onOpenURL { url in Task { await appState.open(url) } }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: Task { await appState.becameActive() }
            case .background: appState.enteredBackground()
            default: break
            }
        }
    }
}
