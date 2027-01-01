//
//  OpenListIntent.swift
//  Stashh
//

import AppIntents

/// What a tap on a list in Spotlight does, and "Open my … list in Stashh".
struct OpenListIntent: OpenIntent {
    static let title: LocalizedStringResource = "intent.openList"

    @Parameter(title: "intent.list", requestValueDialog: "intent.whichList")
    var target: ListEntity

    @Dependency private var app: AppState

    func perform() async throws -> some IntentResult {
        await app.show(listId: target.id)
        return .result()
    }
}
