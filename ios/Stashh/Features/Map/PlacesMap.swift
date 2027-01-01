//
//  PlacesMap.swift
//  Stashh
//

import SwiftUI

/// Places on the map, as both map pages show them: it goes to the one that is open, and knows the weather
/// over the part in view.
struct PlacesMap: View {
    let page: MapPage
    let places: [Place]
    let model: MapViewModel
    /// The place the page is about while none is open.
    var front: String?
    /// How much of the bottom lies under other things.
    var coveredBottom: CGFloat = 0
    let open: (Place) -> Void

    private static let settling = Duration.milliseconds(300)

    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(WeatherStore.self) private var weather
    @Environment(Router.self) private var router
    @Environment(TipTranslations.self) private var translations
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isInFront: Bool { router.mapInFront == page }

    /// The place whose half-height card is up. Under the full card nobody sees the map.
    private var visited: Place? {
        guard isInFront, router.isPlaceUp, router.placeDetent == .medium else { return nil }
        return router.openPlaceId.flatMap(library.place)
    }

    var body: some View {
        LibraryMap(
            places: places,
            selectedId: router.openPlaceId ?? front,
            here: location.coordinate,
            move: model.move,
            coveredBottom: coveredBottom,
            showsTips: isInFront && router.sheet == nil,
            words: { translations.text(for: $0) ?? $0.summary },
            open: open,
            tappedGround: router.closePlace,
            rested: { model.rested(at: $0, metersAcross: $1) }
        )
        .ignoresSafeArea()
        .onChange(of: visited?.id) { visitOpenPlace() }
        .task(id: model.lookedAt) {
            // Swipes in a row are one move.
            try? await Task.sleep(for: Self.settling)
            guard !Task.isCancelled else { return }
            await weather.refresh(at: model.lookedAt)
        }
        .sensoryFeedback(.selection, trigger: router.openPlaceId) { _, id in isInFront && id != nil }
    }

    private func visitOpenPlace() {
        if let location = visited?.location {
            model.visit(location, animated: !reduceMotion)
        } else {
            model.endVisit()
        }
    }
}
