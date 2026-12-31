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
    @State private var mapHeight: CGFloat = 0
    @State private var railTop: CGFloat?

    /// Between a card reaching the middle and the map leaving for it: a fling is one move.
    private static let turning = Duration.milliseconds(150)

    private var nearby: [Place] { model.nearby.compactMap(library.place) }

    private var visible: [Place] { model.filters.apply(to: library.places, origin: location.coordinate) }

    /// The place whose half-height card is up. Under the full card nobody sees the map.
    private var visited: Place? {
        guard router.tab == .map, router.placeDetent == .medium else { return nil }
        return router.openPlaceId.flatMap(library.place)
    }

    var body: some View {
        LibraryMap(
            places: visible,
            selectedId: router.openPlaceId ?? model.front,
            here: location.coordinate,
            move: model.move,
            coveredBottom: railTop.map { max(0, mapHeight - $0) } ?? 0,
            open: { router.open($0, entry: .mapPin) },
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
            VStack(spacing: 0) {
                HStack(alignment: .bottom) {
                    if !nearby.isEmpty { closeNearby }
                    Spacer()
                    controls
                }
                .padding(Spacing.gutter)
                if !nearby.isEmpty { rail }
            }
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.soft), value: nearby.isEmpty)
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
                Button {
                    // The filter is about the whole map again.
                    model.browse([])
                    isFiltering = true
                } label: {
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
    }

    private var rail: some View {
        NearbyRail(places: nearby, front: $model.front) { place in
            model.front = place.id
            router.open(place, entry: .nearby)
        }
        .padding(.bottom, Spacing.gutter)
        // The place's sheet is glass: the cards would show through it.
        .opacity(router.openPlaceId == nil ? 1 : 0)
        .animation(Motion.fade, value: router.openPlaceId == nil)
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { railTop = $0 }
        .onDisappear { railTop = nil }
        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
    }

    private var closeNearby: some View {
        Button { model.browse([]) } label: {
            Image(systemName: "xmark")
                .foregroundStyle(AppColor.textPrimary)
                .frame(width: Spacing.xxl, height: Spacing.section)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .controlSize(.large)
        .accessibilityLabel(Text(.commonClose))
        .transition(.scale(scale: Motion.enterScale).combined(with: .opacity))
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
        model.browse(request.cards)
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
