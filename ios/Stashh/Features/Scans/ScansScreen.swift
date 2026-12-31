//
//  ScansScreen.swift
//  Stashh
//

import SwiftUI

/// The posts the person has sent, each with the places it brought or why it brought none.
struct ScansScreen: View {
    @Environment(AnalysisStore.self) private var analyses
    @State private var model: ScansModel

    init(repository: any RecognitionsRepositoryProtocol) {
        _model = State(initialValue: ScansModel(repository: repository))
    }

    var body: some View {
        ScansContent(model: model)
            .pageBackground()
            .navigationTitle(Text(.scansTitle))
            .toolbarTitleDisplayMode(.inline)
            // Again at each step of one under way, which is followed for the whole app.
            .task(id: analyses.running) { await model.load() }
    }
}
