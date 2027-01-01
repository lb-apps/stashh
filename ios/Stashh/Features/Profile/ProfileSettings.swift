//
//  ProfileSettings.swift
//  Stashh
//

import SwiftUI

struct ProfileSettings: View {
    @Environment(LocationStore.self) private var location
    @Environment(\.openURL) private var openURL
    @Environment(\.locale) private var locale

    /// The language the app is in, named in itself.
    private var language: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        return Locale(identifier: code).localizedString(forIdentifier: code)?.capitalized(with: locale) ?? code
    }

    var body: some View {
        Section {
            Button(action: openSettings) {
                LabeledContent {
                    Text(language).foregroundStyle(AppColor.textSecondary)
                } label: { Text(.profileLanguage).foregroundStyle(AppColor.textPrimary) }
            }
            LabeledContent {
                Group {
                    switch location.status {
                    case .granted, .locating: EmptyView()
                    case .unknown: Button(.profileTurnOn) { Task { _ = await location.request(from: .profile) } }
                    case .denied: Button(.commonSettings, action: openSettings)
                    }
                }
                .buttonStyle(.glass)
                .foregroundStyle(AppColor.accent)
            } label: {
                Text(.profileLocation)
                Text(locationHint).foregroundStyle(AppColor.textSecondary)
            }
        } header: { Text(.profileSettings) }
    }

    private var locationHint: LocalizedStringResource {
        switch location.status {
        case .unknown: .profileLocationUnknown
        case .locating: .homeLocating
        case .granted: .profileLocationOn
        case .denied: .profileLocationOff
        }
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
    }
}
