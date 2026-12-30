//
//  MapScreen.swift
//  Stashh
//

import MapKit
import SwiftUI

/// Every place on one map: a tap opens the place, a filter narrows them.
struct MapScreen: View {
    private static let settling = Duration.milliseconds(300)
    /// Dots, as maps draw a way on foot.
    private static let footsteps = StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [0.1, 8])

    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(WeatherStore.self) private var weather
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var model = MapViewModel()
    @State private var width = 0.0
    @State private var hasFramed = false
    @State private var isFiltering = false

    private var visible: [Place] { model.filters.apply(to: library.places, origin: location.coordinate) }

    /// The place whose half-height card is up. Under the full card nobody sees the map.
    private var visited: Place? {
        guard router.tab == .map, router.placeDetent == .medium else { return nil }
        return router.openPlaceId.flatMap(library.place)
    }

    /// Everything the pins depend on besides the camera.
    private struct PinInput: Equatable {
        let places: [Place]
        let selected: String?
    }

    var body: some View {
        let input = PinInput(places: visible, selected: router.openPlaceId)
        Map(position: $model.camera) {
            if let here = location.coordinate {
                ForEach(model.rings, id: \.self) { minutes in
                    let radius = WalkingRings.radius(minutes: minutes)
                    MapCircle(center: here.clLocation, radius: radius)
                        // The washes add up, so the near ground glows more than the far.
                        .foregroundStyle(AppColor.accent.opacity(0.04))
                        .stroke(AppColor.accent.opacity(0.35), style: Self.footsteps)
                    Annotation("", coordinate: here.north(by: radius).clLocation, anchor: .center) {
                        RingLabel(minutes: minutes)
                    }
                }
            }
            UserAnnotation()
            ForEach(model.pins) { pin in
                Annotation(pin.places[0].name, coordinate: pin.coordinate.clLocation, anchor: .center) {
                    PinButton(pin: pin, router: router, model: model) { tap(pin) }
                }
                .annotationTitles(.hidden)
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .mapControls {
            MapCompass()
        }
        .mapCameraKeyframeAnimator(trigger: model.flight) { camera in
            (model.flight ?? MapFlight(to: .level, altitude: camera.distance)).keyframes(from: camera)
        }
        .task(id: model.flight) { await layOutOnArrival() }
        .onGeometryChange(for: Double.self) { $0.size.width } action: { width = $0 }
        .onChange(of: visited?.id) { visitOpenPlace() }
        .onMapCameraChange(frequency: .onEnd) { context in
            model.cameraMoved(to: context, width: width)
            withAnimation(Motion.pop) { model.layOut(input.places, selected: input.selected) }
            withAnimation(Motion.fade) { model.layOutRings() }
        }
        .task(id: model.lookedAt) {
            // Swipes in a row are one move.
            try? await Task.sleep(for: Self.settling)
            guard !Task.isCancelled else { return }
            await weather.refresh(at: model.lookedAt)
        }
        .onChange(of: input) { _, input in
            withAnimation(Motion.pop) { model.layOut(input.places, selected: input.selected) }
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

    // MARK: Pins

    private func tap(_ pin: MapPin) {
        if pin.isCluster {
            withAnimation(reduceMotion ? nil : Motion.soft) { model.frame(pin.places.compactMap(\.location)) }
        } else {
            router.open(pin.places[0], entry: .mapPin)
        }
    }

    /// The pins the camera leaves behind stay until it is there.
    private func layOutOnArrival() async {
        guard let flight = model.flight else { return }
        try? await Task.sleep(for: .seconds(flight.duration))
        guard !Task.isCancelled else { return }
        model.arrive()
        withAnimation(Motion.pop) { model.layOut(visible, selected: router.openPlaceId) }
        withAnimation(Motion.fade) { model.layOutRings() }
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
            withAnimation(reduceMotion ? nil : Motion.soft) { model.focus(on: coordinate) }
        }
    }

    // MARK: Requests

    /// All of the library the first time the map opens, unless another screen asked for something.
    private func frameOnce() {
        guard !hasFramed, library.phase == .ready, router.mapRequest == nil else { return }
        hasFramed = true
        model.frame(Self.home(of: library.places))
    }

    private func take(_ request: MapRequest?) {
        guard let request else { return }
        hasFramed = true
        router.mapRequest = nil
        withAnimation(reduceMotion ? nil : Motion.soft) {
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
    }

    /// The city with the most places: a library with one place abroad does not open on two continents.
    private static func home(of places: [Place]) -> [Coordinate] {
        let city = places.counted(by: \.city).first?.key
        let points = places.filter { $0.city == city }.compactMap(\.location)
        return points.isEmpty ? places.compactMap(\.location) : points
    }
}

// MARK: - PinButton

/// Reads the router and the model itself: MapKit hosts an annotation's content on its own and does
/// not redraw it when only the map's body changes.
private struct PinButton: View {
    let pin: MapPin
    let router: Router
    let model: MapViewModel
    let action: () -> Void

    var body: some View {
        let place = pin.places[0]
        Button(action: action) {
            Group {
                if pin.isCluster {
                    ClusterPinView(count: pin.places.count)
                } else {
                    MapPinView(
                        category: place.categoryGroup,
                        name: place.name,
                        isSelected: router.openPlaceId == place.id,
                        scale: model.pinScale
                    )
                    .animation(Motion.pop, value: router.openPlaceId)
                }
            }
            .frame(minWidth: Spacing.hitMin, minHeight: Spacing.hitMin)
            .contentShape(.circle)
        }
        .buttonStyle(.pressableTight)
        .modifier(PinDrop())
        .accessibilityLabel(pin.isCluster ? Text(.mapCluster(pin.places.count)) : Text(place.name))
    }
}

// MARK: - RingLabel

/// How long the walk to a circle around the person is, written on its northern edge.
private struct RingLabel: View {
    let minutes: Int

    var body: some View {
        HStack(spacing: Spacing.xxs) {
            Image(systemName: "figure.walk").imageScale(.small)
            Text(.mapWalkMinutes(minutes))
        }
        .textStyle(.numeralCaption)
        .foregroundStyle(AppColor.accent)
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.xxs)
        .background(AppColor.surfaceCard, in: .capsule)
        .elevation(.thumb)
        // The circles do not grow with the text, so larger labels would touch.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - PinDrop

/// A pin springs up where it lands.
private struct PinDrop: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasLanded = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(hasLanded || reduceMotion ? 1 : 0.3, anchor: .center)
            .opacity(hasLanded ? 1 : 0)
            .onAppear {
                withAnimation(Motion.respecting(reduceMotion: reduceMotion, Motion.pop)) { hasLanded = true }
            }
    }
}
