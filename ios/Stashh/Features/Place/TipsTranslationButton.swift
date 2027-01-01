//
//  TipsTranslationButton.swift
//  Stashh
//

import SwiftUI
import Translation

/// Under the tips: back to the words as Stashh wrote them, or, where the iPhone does not have the
/// language yet, the system's offer to fetch it.
struct TipsTranslationButton: View {
    let isTranslated: Bool
    @Binding var showsOriginal: Bool

    @Environment(TipTranslations.self) private var translations
    @State private var download: TranslationSession.Configuration?

    var body: some View {
        Group {
            if isTranslated {
                Button(showsOriginal ? .tipsShowTranslation : .tipsShowOriginal, systemImage: "translate") { showsOriginal.toggle() }
            } else if translations.readiness == .needsDownload {
                Button(.tipsTranslate, systemImage: "translate", action: fetch)
            }
        }
        .buttonStyle(.glass)
        .textStyle(.caption.weight(.semibold))
        .translationTask(download, action: prepare)
    }

    private func fetch() {
        // Asked again after a no: the same request would not run twice.
        if download == nil {
            download = translations.request
        } else {
            download?.invalidate()
        }
    }

    @concurrent private func prepare(_ session: TranslationSession) async {
        // Said no, or offline: the button stays for another time.
        guard (try? await session.prepareTranslation()) != nil else { return }
        await translations.languageArrived()
    }
}
