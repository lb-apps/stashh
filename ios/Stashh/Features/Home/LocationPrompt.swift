//
//  LocationPrompt.swift
//  Stashh
//

import SwiftUI

/// Asks for the person's position, or points to Settings once they have said no.
struct LocationPrompt: View {
    @Environment(LocationStore.self) private var location
    @Environment(\.openURL) private var openURL

    var body: some View {
        if location.status == .denied {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                Text(.homeLocationOff)
                    .textStyle(.body)
                    .foregroundStyle(AppColor.textSecondary)
                StarterButton(title: .commonSettings, symbol: "gear") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
        } else {
            StarterButton(
                title: location.status == .locating ? .homeLocating : .homeUseLocation,
                symbol: "location.fill",
                isBusy: location.status == .locating
            ) {
                Task { _ = await location.request(from: .homePrompt) }
            }
        }
    }
}
