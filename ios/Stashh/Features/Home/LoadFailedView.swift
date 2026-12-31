//
//  LoadFailedView.swift
//  Stashh
//

import SwiftUI

/// Something could not be loaded and there is nothing older to show.
struct LoadFailedView: View {
    let isOffline: Bool
    let retry: () async -> Void
    @State private var isRetrying = false

    var body: some View {
        ContentUnavailableView {
            Label(.errorLoadTitle, systemImage: isOffline ? "wifi.slash" : "exclamationmark.triangle")
        } description: {
            Text(isOffline ? .errorLoadOffline : .errorGeneric)
        } actions: {
            Button(action: tryAgain) {
                Text(.commonRetry).textStyle(.label)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .disabled(isRetrying)
        }
    }

    private func tryAgain() {
        isRetrying = true
        Task {
            await retry()
            isRetrying = false
        }
    }
}
