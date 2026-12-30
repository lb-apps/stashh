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
    @State private var isFiltering = false

    private var visible: [Place] { model.filters.apply(to: library.places, origin: location.coordinate) }

    /// The place whose half-height card is up. Under the full card nobody sees the map.
    private var visited: Place? {
        guard router.tab == .map, router.placeDetent == .medium else { return nil }
        return router.openPlaceId.flatMap(library.place)
    }

    var body: some View {
        LibraryMap(
            places: visible,
            selectedId: router.openPlaceId,
            here: location.coordinate,
            move: model.move,
            open: { router.open($0, entry: .mapPin) },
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
        .overlay(alignment: .bottomTrailing) { controls }
        .sheet(isPresented: $isFiltering) { MapFilterSheet(filters: $model.filters) }
        .sensoryFeedback(.selection, trigger: router.openPlaceId) { _, id in id != nil }
    }

    private func visitOpenPlace() {
        if let location = visited?.location {
            model.visit(location, animated: !reduceMotion)
        } else {
            model.endVisit()
        }
    }

    // MARK: Controls

    private var controls: some View {
        GlassEffectContainer(spacing: Spacing.lg) {
            VStack(spacing: Spacing.lg) {
                Button { isFiltering = true } label: {
                    Image(systemName: "line.3.horizontal.decrease")
                        .symbolVariant(model.filters.isActive ? .circle.fill : .none)
                        .contentTransition(.symbolEffect(.replace))
                        .foregroundStyle(model.filters.isActive ? AppColor.accent : AppColor.textPrimary)
                        .frame(width: Spacing.xxl, height: Spacing.section)
                }
                .accessibilityLabel(Text(model.filters.isActive ? .filterActive : .filterTitle))

                Button(action: showPerson) {
                    Image(systemName: location.status == .denied ? "location.slash" : "location.fill")
                        .symbolEffect(.pulse, isActive: location.status == .locating)
                        .foregroundStyle(location.coordinate == nil ? AppColor.textPrimary : AppColor.accent)
                        .frame(width: Spacing.xxl, height: Spacing.section)
                }
                .accessibilityLabel(Text(.mapRecenter))
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.large)
        }
        .padding(Spacing.gutter)
    }

    private func showPerson() {
        Task {
            if location.coordinate == nil {
                guard await location.request(from: .map) else { return }
            }
            guard let coordinate = location.coordinate else {
                // The first fix is on its way; the map goes there when it comes.
                router.mapRequest = MapRequest(frame: .nearby, filters: model.filters)
                return
            }
            model.focus(on: coordinate)
        }
    }

    // MARK: Requests

    /// All of the library the first time the map opens, unless another screen asked for something.
    private func frameOnce() {
        guard !hasFramed, library.phase == .ready, router.mapRequest == nil else { return }
        hasFramed = true
        model.frame(Self.home(of: library.places), animated: false)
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
                model.frame(Self.home(of: library.places))
            }
        }
    }

    /// The city with the most places: a library with one place abroad does not open on two continents.
    private static func home(of places: [Place]) -> [Coordinate] {
        let city = places.counted(by: \.city).first?.key
        let points = places.filter { $0.city == city }.compactMap(\.location)
        return points.isEmpty ? places.compactMap(\.location) : points
    }
}
