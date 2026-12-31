//
//  ScansScreen.swift
//  Stashh
//

import SwiftUI

// MARK: - ScansScreen

/// The posts the person has sent, each with the places it brought or why it brought none.
struct ScansScreen: View {
    @Environment(AnalysisStore.self) private var analyses
    @State private var model: ScansModel

    init(repository: any RecognitionsRepositoryProtocol) {
        _model = State(initialValue: ScansModel(repository: repository))
    }

    var body: some View {
        content
            .pageBackground()
            .navigationTitle(Text(.scansTitle))
            .toolbarTitleDisplayMode(.inline)
            // Again at each step of one under way, which is followed for the whole app.
            .task(id: analyses.running) { await model.load() }
    }

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(let isOffline):
            LoadFailedView(isOffline: isOffline) { await model.load() }
        case .ready(let scans) where scans.isEmpty:
            EmptyLibraryView()
        case .ready(let scans):
            List(scans) { scan in
                if scan.placeCount > 0 {
                    NavigationLink(value: ProfilePage.scan(scan)) { ScanRow(scan: scan) }
                } else {
                    ScanRow(scan: scan)
                }
            }
            .formBackground()
            .refreshable { await model.load() }
            .animation(Motion.soft, value: scans)
        }
    }
}

// MARK: - ScanRow

private struct ScanRow: View {
    let scan: RecognitionSummary

    var body: some View {
        HStack(spacing: Spacing.xl) {
            PostCover(url: scan.sourceThumbnailUrl)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(title)
                    .runsWithTheScreen()
                    .textStyle(scan.placeCount > 0 ? .label : .body)
                    .foregroundStyle(scan.placeCount > 0 ? AppColor.textPrimary : AppColor.textSecondary)
                    .lineLimit(scan.placeCount > 0 ? 2 : nil)
                Text(byline).runsWithTheScreen().textStyle(.caption).foregroundStyle(AppColor.textSecondary).lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        if !scan.status.isSettled { return String(localized: scan.stageTitle) }
        if scan.placeCount == 0 { return String(localized: scan.emptyReason.message) }
        let names = (scan.places ?? []).compactMap(\.name)
        return names.isEmpty ? scan.author ?? "" : names.formatted(.list(type: .and))
    }

    private var byline: String {
        [scan.author, scan.createdAt.formatted(.relative(presentation: .named))].compactMap(\.self).joined(separator: " · ")
    }
}

/// A post's cover, or a sign for a post without one, as a story.
struct PostCover: View {
    let url: String?

    var body: some View {
        Group {
            if let url = url.flatMap(URL.init(string:)) {
                RemotePhoto(url: url, maxPixels: PlacePhoto.maxPixels(drawnSize: 72)) { sign }.id(url)
            } else {
                sign
            }
        }
        .frame(width: 54, height: 72)
        .clipShape(.rounded(Radius.sm))
        .accessibilityHidden(true)
    }

    private var sign: some View {
        AppColor.fill.overlay {
            Image(systemName: "play.rectangle.fill").font(.title3).foregroundStyle(AppColor.textTertiary)
        }
    }
}

extension RecognitionSummary {
    var author: String? { authorUsername?.asHandle }
}

// MARK: - ScanScreen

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

/// A post's places as the library has them now, in the post's order.
struct FoundPlaces {
    let saved: [Place]
    /// Names of those that are not in the library, as after being removed.
    let missing: [String]

    init(scan: RecognitionSummary, library: [Place]) {
        let byGoogleId = Dictionary(library.compactMap { place in place.googlePlaceId.map { ($0, place) } }) { first, _ in first }
        var saved: [Place] = []
        var missing: [String] = []
        for found in scan.places ?? [] {
            if let place = found.googlePlaceId.flatMap({ byGoogleId[$0] }) {
                if !saved.contains(where: { $0.id == place.id }) { saved.append(place) }
            } else if let name = found.name {
                missing.append(name)
            }
        }
        self.saved = saved
        self.missing = missing
    }
}
