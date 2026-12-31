//
//  StashhApp.swift
//  Stashh
//

import SwiftUI

@main
struct StashhApp: App {

    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .environment(appState.library)
                .environment(appState.analyses)
                .environment(appState.account)
                .environment(appState.location)
                .environment(appState.weather)
                .environment(appState.router)
                .environment(\.analytics, appState.analytics)
                .tint(AppColor.accent)
        }
    }
}
