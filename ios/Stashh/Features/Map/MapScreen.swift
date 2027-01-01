//
//  MapScreen.swift
//  Stashh
//

import SwiftUI

/// Every place on one map: a tap opens the place, a filter narrows them.
struct MapScreen: View {
    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(WeatherStore.self) private var weather
    @Environment(Router.self) private var router

    @State private var model = MapViewModel()
    @State private var hasFramed = false

    private var visible: [Place] { model.filters.apply(to: library.places, origin: location.coordinate) }

    var body: some View {
        PlacesMap(page: .library, places: visible, model: model) { router.open($0, entry: .mapPin) }
            .onChange(of: router.mapRequest, initial: true) { take($1) }
            .onChange(of: library.phase, initial: true) { frameOnce() }
            .overlay(alignment: .topLeading) {
                if let current = weather.current {
                    WeatherButton(weather: current, areaName: weather.areaName)
                        .buttonStyle(.glass)
                        .buttonBorderShape(.capsule)
                        .controlSize(.large)
                        .padding(Spacing.gutter)
                        // The compass is in the other corner.
                        .padding(.trailing, Spacing.hitMin)
                        .transition(.enter)
                }
            }
            .animation(Motion.pop, value: weather.current)
            .animation(Motion.fade, value: weather.areaName)
            .overlay(alignment: .bottomTrailing) {
                MapControls(model: model).padding(Spacing.gutter)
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
