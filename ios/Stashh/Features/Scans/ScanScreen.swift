//
//  ScanScreen.swift
//  Stashh
//

import SwiftUI

/// One post and the places it brought.
struct ScanScreen: View {
    let scan: RecognitionSummary
    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router
    @State private var opened: Place?

    var body: some View {
        let found = FoundPlaces(scan: scan, library: library.places)
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.section) {
                SourceCard(source: PlaceSource(
                    url: scan.sourceUrl, type: scan.sourceType,
                    thumbnailUrl: scan.sourceThumbnailUrl, authorUsername: scan.authorUsername
                ))
                PlaceGrid(places: found.saved, entry: .scan, onOpen: open).padding(.horizontal, Spacing.gutter)
                if !found.missing.isEmpty {
                    PageSection(title: .scansNotSaved) {
                        Text(found.missing, format: .list(type: .and)).runsWithTheScreen().textStyle(.body).foregroundStyle(AppColor.textSecondary)
                    }
                }
            }
            .padding(.vertical, Spacing.xl)
        }
        .groupBoxStyle(.rounded)
        .backgroundStyle(AppColor.surfaceCard)
        .pageBackground()
        // The post's card has the name on it already.
        .navigationTitle(Text(verbatim: scan.author ?? ""))
        .toolbar(removing: .title)
        .toolbarTitleDisplayMode(.inline)
        .sheet(item: $opened) { PlaceSheet(placeId: $0.id, isOverMap: false) }
    }

    private func open(_ place: Place) {
        router.prepare(entry: .scan)
        opened = place
    }
}
