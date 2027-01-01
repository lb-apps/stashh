//
//  MapScreen.swift
//  Stashh
//

import SwiftUI

/// Every place on one map: a tap opens the place, a filter narrows them.
struct MapScreen: View {
    private static let settling = Duration.milliseconds(300)

    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(WeatherStore.self) private var weather
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var model = MapViewModel()
    @State private var hasFramed = false
    @State private var mapHeight: CGFloat = 0
    @State private var railTop: CGFloat?

    /// Between a card reaching the middle and the map leaving for it: a fling is one move.
    private static let turning = Duration.milliseconds(150)

    private var nearby: [Place] { model.nearby.compactMap(library.place) }

    private var visible: [Place] { model.filters.apply(to: library.places, origin: location.coordinate) }

    /// The place whose half-height card is up. Under the full card nobody sees the map.
    private var visited: Place? {
        guard router.tab == .map, router.isPlaceUp, router.placeDetent == .medium else { return nil }
        return router.openPlaceId.flatMap(library.place)
    }

    var body: some View {
        LibraryMap(
            places: visible,
            selectedId: router.openPlaceId ?? model.front,
            here: location.coordinate,
            move: model.move,
            coveredBottom: railTop.map { max(0, mapHeight - $0) } ?? 0,
            showsTips: router.tab == .map && router.sheet == nil,
            open: { router.open($0, entry: .mapPin) },
            tappedGround: router.closePlace,
            rested: { model.rested(at: $0, metersAcross: $1) }
        )
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { mapHeight = $0 }
        .ignoresSafeArea()
        .onChange(of: visited?.id) { visitOpenPlace() }
        .task(id: model.front) {
            guard let place = model.front.flatMap(library.place)?.location else { return }
            try? await Task.sleep(for: Self.turning)
            if !Task.isCancelled { model.lookAtFront(place, person: location.coordinate) }
        }
        .task(id: model.lookedAt) {
            // Swipes in a row are one move.
            try? await Task.sleep(for: Self.settling)
            guard !Task.isCancelled else { return }
            await weather.refresh(at: model.lookedAt)
        }
        .onChange(of: router.mapRequest, initial: true) { take($1) }
        .onChange(of: library.phase, initial: true) { frameOnce() }
        .overlay(alignment: .topLeading) {
            if let current = weather.current {
                WeatherButton(weather: current, areaName: weather.areaName)
                    .padding(Spacing.gutter)
                    // The compass is in the other corner.
                    .padding(.trailing, Spacing.hitMin)
                    .transition(.scale(scale: Motion.enterScale).combined(with: .opacity))
            }
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.pop), value: weather.current)
        .animation(Motion.fade, value: weather.areaName)
        .overlay(alignment: .bottom) {
            MapBottomBar(model: model, nearby: nearby, railTop: $railTop)
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.soft), value: nearby.isEmpty)
        .sensoryFeedback(.selection, trigger: router.openPlaceId) { _, id in id != nil }
    }

    private func visitOpenPlace() {
        if let location = visited?.location {
            model.visit(location, animated: !reduceMotion)
        } else {
            model.endVisit()
        }
    }

    // MARK: Requests

    /// All of the library the first time the map opens, unless another screen asked for something.
    private func frameOnce() {
        guard !hasFramed, library.phase == .ready, router.mapRequest == nil else { return }
        hasFramed = true
        model.frame(library.index.homePoints, animated: false)
    }

    private func take(_ request: MapRequest?) {
        guard let request else { return }
        hasFramed = true
        router.mapRequest = nil
        model.filters = request.filters
        model.browse(request.cards)
        switch request.frame {
        case .points(let points):
            model.frame(points)
        case .nearby:
            if let coordinate = location.coordinate {
                model.focus(on: coordinate)
            } else {
                model.frame(library.index.homePoints)
            }
        }
    }
}
