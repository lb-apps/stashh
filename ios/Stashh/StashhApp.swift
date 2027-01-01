//
//  StashhApp.swift
//  Stashh
//

import AppIntents
import SwiftUI

@main
struct StashhApp: App {

    @State private var appState: AppState

    init() {
        let appState = AppState()
        _appState = State(initialValue: appState)
        AppDependencyManager.shared.add(dependency: appState)
    }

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
                .environment(appState.tips)
                .environment(\.analytics, appState.analytics)
                .tint(AppColor.accent)
        }
    }
}
