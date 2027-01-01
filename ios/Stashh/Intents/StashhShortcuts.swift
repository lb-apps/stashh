//
//  StashhShortcuts.swift
//  Stashh
//

import AppIntents

/// What works by voice, in Spotlight and on the Action button from the moment the app is installed.
/// The phrases in the other languages are in `AppShortcuts.xcstrings`.
struct StashhShortcuts: AppShortcutsProvider {
    static let shortcutTileColor: ShortcutTileColor = .blue

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NearbyPlacesIntent(),
            phrases: [
                "What's near me in \(.applicationName)",
                "Show \(.applicationName) places near me",
                "Nearby \(.applicationName) places",
            ],
            shortTitle: "intent.nearby",
            systemImageName: "location.fill"
        )
        AppShortcut(
            intent: OpenPlaceIntent(),
            phrases: [
                "Open \(\.$target) in \(.applicationName)",
                "Show \(\.$target) in \(.applicationName)",
            ],
            shortTitle: "intent.openPlace",
            systemImageName: "mappin"
        )
        AppShortcut(
            intent: OpenListIntent(),
            phrases: [
                "Open my \(\.$target) list in \(.applicationName)",
                "Show my \(\.$target) list in \(.applicationName)",
            ],
            shortTitle: "intent.openList",
            systemImageName: "rectangle.stack.fill"
        )
    }
}
