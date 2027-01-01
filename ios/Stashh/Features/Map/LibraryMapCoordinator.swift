//
//  LibraryMapCoordinator.swift
//  Stashh
//

import MapKit
import SwiftUI

@MainActor
final class LibraryMapCoordinator: NSObject {
    var reduceMotion = false

    private weak var map: LibraryMapView?
    private var open: (Place) -> Void = { _ in }
    private var rested: (Coordinate, Double) -> Void = { _, _ in }
    private var tappedGround: () -> Void = {}

    private var pins: [String: PlaceAnnotation] = [:]
    /// Added and not on screen yet; pins that only leave a cluster do not land again.
    private var fresh: Set<String> = []
    private var selectedId: String?
    private var pinScale = 0.65
    /// Places whose name is written on the map, on which side, and when that was last looked at.
    private var named: [String: HorizontalEdge] = [:]
    private var namedAt = 0.0
    private var isNamingDue = false
    private var nameSizes: [String: CGSize] = [:]

    private var here: Coordinate?
    private var rings: [Ring] = []

    private var coveredBottom: CGFloat = 0
    /// The map's own, without the safe area the system adds: read back later, it would be added again.
    private var margins = UIEdgeInsets.zero
    private var move: MapMove?
    /// What the map was framed on, until somebody takes it elsewhere.
    private var framed: MKCoordinateRegion?
    private var waiting: MapMove?
    private var flight: MapFlight?
    private var link: CADisplayLink?
    private var clock = (last: 0.0, elapsed: 0.0)
    /// What the finger on the map has just ended.
    private var interrupted: MapFlight.Destination?

    private let tips = MapTipShow()
    private var showsTips = false
    private var words: (VenueRecommendation) -> String = \.summary

    /// Closer than one place's own map: places in one street have to come apart.
    private static let clusterSpan = 0.001_5
    /// Between two looks at which names fit while the map moves, in seconds.
    private static let namingPause = 0.12
    /// The blue dot with its white ring.
    private static let personSize = CGSize(width: 24, height: 24)
    /// Dots, as maps draw a way on foot.
    private static let footsteps: [NSNumber] = [0.1, 8]

    private struct Ring {
        let minutes: Int
        let circle: MKCircle
        let label: RingAnnotation
    }

    func attach(to map: LibraryMapView) {
        self.map = map
        map.delegate = self
        margins = map.layoutMargins
        let style = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        style.pointOfInterestFilter = .excludingAll
        map.preferredConfiguration = style
        map.tintColor = UIColor(AppColor.accent)
        map.register(PlacePinView.self, forAnnotationViewWithReuseIdentifier: PlacePinView.reuseId)
        map.register(ClusterView.self, forAnnotationViewWithReuseIdentifier: ClusterView.reuseId)
        map.register(RingLabelView.self, forAnnotationViewWithReuseIdentifier: RingLabelView.reuseId)
        map.sized = { [weak self] in
            guard let self, let move = waiting else { return }
            waiting = nil
            perform(move)
        }
        map.barsMoved = { [weak self] in
            guard let self, let map = self.map else { return }
            layMargins()
            if let framed { map.setRegion(framed, animated: false) }
        }

        let touch = UILongPressGestureRecognizer(target: self, action: #selector(touched))
        touch.minimumPressDuration = 0
        touch.cancelsTouchesInView = false
        touch.delegate = self
        map.addGestureRecognizer(touch)

        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
        tap.cancelsTouchesInView = false
        tap.delegate = self
        map.addGestureRecognizer(tap)
    }

    func update(to next: LibraryMap) {
        open = next.open
        words = next.words
        rested = next.rested
        tappedGround = next.tappedGround
        if next.coveredBottom != coveredBottom {
            coveredBottom = next.coveredBottom
            layMargins()
        }
        lay(next.places)
        select(next.selectedId)
        if next.here != here {
            here = next.here
            map?.showsUserLocation = here != nil
            layRings(afresh: true)
        }
        if next.move != move {
            move = next.move
            if let move { perform(move) }
        }
        if next.showsTips != showsTips {
            showsTips = next.showsTips
            if showsTips { startTips() } else { stopTips() }
        }
    }

    /// MapKit fits what it shows into its margins, and keeps its name and the legal link inside them.
    private func layMargins() {
        guard let map else { return }
        var next = margins
        next.bottom += max(0, coveredBottom - map.safeAreaInsets.bottom)
        map.layoutMargins = next
    }

    func stop() {
        stopFlight()
        stopTips()
    }

    // MARK: Pins

    private func lay(_ places: [Place]) {
        guard let map else { return }
        let located = places.compactMap { place in place.location.map { (place, $0) } }
        let ids = Set(located.map(\.0.id))
        let gone = pins.filter { !ids.contains($0.key) }
        map.removeAnnotations(Array(gone.values))
        for id in gone.keys {
            pins[id] = nil
            nameSizes[id] = nil
            fresh.remove(id)
        }

        var added: [PlaceAnnotation] = []
        for (place, location) in located {
            guard let pin = pins[place.id] else {
                let pin = PlaceAnnotation(place: place, at: location)
                pins[place.id] = pin
                fresh.insert(place.id)
                added.append(pin)
                continue
            }
            guard pin.place != place else { continue }
            if pin.place.location != location { pin.coordinate = location.clLocation }
            pin.place = place
            nameSizes[place.id] = nil
            if let view = map.view(for: pin) as? PlacePinView { show(pin, in: view) }
        }
        map.addAnnotations(added)
        layNamesSoon()
    }

    private func show(_ pin: PlaceAnnotation, in view: PlacePinView) {
        view.show(pin.place, scale: pinScale) { [weak self, weak pin] in
            if let pin { self?.open(pin.place) }
        }
    }

    private func select(_ id: String?) {
        guard id != selectedId, let map else { return }
        let changed = [selectedId, id].compactMap(\.self)
        selectedId = id
        for id in changed {
            guard let pin = pins[id] else { continue }
            if let view = map.view(for: pin) as? PlacePinView, view.cluster == nil {
                view.isChosen = id == selectedId
            } else {
                // Inside a cluster it has nothing to show; coming back, it stands alone.
                map.removeAnnotation(pin)
                map.addAnnotation(pin)
            }
        }
        layNamesSoon()
    }

    private func layPinScale() {
        guard let map, !map.bounds.isEmpty else { return }
        let next = PinScale.at(longitudeSpan: MapCamera(map.camera).longitudeSpan(aspect: aspect(of: map)))
        // Smaller steps than this nobody sees.
        guard abs(next - pinScale) > 0.01 else { return }
        pinScale = next
        for pin in pins.values {
            (map.view(for: pin) as? PlacePinView)?.scale = next
        }
    }

    // MARK: Names

    /// Once MapKit is done with what it is changing: pins go in and out of clusters in batches.
    private func layNamesSoon() {
        guard !isNamingDue else { return }
        isNamingDue = true
        Task {
            isNamingDue = false
            layNames()
        }
    }

    /// Writes the names there is room for.
    private func layNames() {
        guard let map, !map.bounds.isEmpty else { return }
        namedAt = CACurrentMediaTime()
        var views: [String: PlacePinView] = [:]
        var laid: [MapLabels.Pin] = []
        var obstacles = rings.map { ring in
            CGRect(around: map.convert(ring.label.coordinate, toPointTo: map), size: RingLabelView.drawnSize)
        }
        if let here {
            obstacles.append(CGRect(around: map.convert(here.clLocation, toPointTo: map), size: Self.personSize))
        }
        for annotation in map.annotations(in: map.visibleMapRect) {
            if let cluster = annotation as? MKClusterAnnotation {
                let side = ClusterPinView.diameter
                obstacles.append(CGRect(around: map.convert(cluster.coordinate, toPointTo: map), size: CGSize(width: side, height: side)))
            } else if let pin = annotation as? PlaceAnnotation, let view = map.view(for: pin) as? PlacePinView, view.cluster == nil {
                let id = pin.place.id
                let side = view.diameter
                let disc = CGRect(around: map.convert(pin.coordinate, toPointTo: map), size: CGSize(width: side, height: side))
                views[id] = view
                if view.isChosen {
                    let name = nameSize(of: pin.place)
                    obstacles.append(MapPinView.chosenFrame(around: CGPoint(x: disc.midX, y: disc.midY), nameWidth: name.width))
                }
                laid.append(MapLabels.Pin(id: id, disc: disc, name: view.isChosen ? nil : nameSize(of: pin.place)))
            }
        }
        named = MapLabels.fitting(
            laid, gap: MapPlaceName.gap, around: obstacles, in: map.bounds,
            isMirrored: map.effectiveUserInterfaceLayoutDirection == .rightToLeft, shown: named
        )
        for (id, view) in views { view.nameSide = named[id] }
    }

    private func nameSize(of place: Place) -> CGSize {
        if let size = nameSizes[place.id] { return size }
        let size = MapPlaceName.size(
            name: place.name, category: place.categoryGroup, type: UIApplication.shared.preferredContentSizeCategory
        )
        nameSizes[place.id] = size
        return size
    }

    // MARK: Rings

    /// - Parameter afresh: The person moved, so the circles that stay move too.
    private func layRings(afresh: Bool = false) {
        guard let map, !map.bounds.isEmpty else { return }
        let minutes = here == nil
            ? [] : WalkingRings.minutes(width: MapCamera(map.camera).metersAcross(aspect: aspect(of: map)))
        guard afresh || minutes != rings.map(\.minutes) else { return }
        let gone = rings.filter { afresh || !minutes.contains($0.minutes) }
        map.removeOverlays(gone.map(\.circle))
        map.removeAnnotations(gone.map(\.label))

        guard let here else {
            rings = []
            return
        }
        rings = minutes.map { minutes in
            if !afresh, let ring = rings.first(where: { $0.minutes == minutes }) { return ring }
            let circle = MKCircle(center: here.clLocation, radius: WalkingRings.radius(minutes: minutes))
            let label = RingAnnotation(minutes: minutes, around: here)
            map.addOverlay(circle, level: .aboveRoads)
            map.addAnnotation(label)
            return Ring(minutes: minutes, circle: circle, label: label)
        }
    }

    private func aspect(of map: MKMapView) -> Double { map.bounds.width / map.bounds.height }

    // MARK: Camera

    private func perform(_ move: MapMove) {
        guard let map else { return }
        guard !map.bounds.isEmpty else {
            waiting = move
            return
        }
        let circled = flight?.destination ?? interrupted
        interrupted = nil
        stopFlight()
        framed = nil
        switch move.kind {
        case .show(let region):
            if !move.isAnimated { framed = region }
            map.setRegion(region, animated: move.isAnimated && !reduceMotion)
        case .stand(let place):
            map.camera = MapFlight.overhead(place, distance: map.camera.centerCoordinateDistance).mkCamera
        case .circle(let place):
            fly(to: .around(place), from: map)
        case .level:
            if case .around(let place) = circled {
                fly(to: .level(over: place), from: map)
            } else {
                fly(to: .level(over: nil), from: map)
            }
        }
    }

    private func fly(to destination: MapFlight.Destination, from map: MKMapView) {
        flight = MapFlight(to: destination, from: MapCamera(map.camera))
        // From this moment on, not from the first frame: the sheet is already on its way.
        clock = (last: CACurrentMediaTime(), elapsed: 0)
        let link = CADisplayLink(target: self, selector: #selector(flyOn))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func flyOn(_ link: CADisplayLink) {
        guard let map, let flight else { return stopFlight() }
        // After a pause, as when the app was away, the flight goes on from where it was.
        let step = min(max(0, link.targetTimestamp - clock.last), 0.1)
        let before = clock.elapsed
        clock = (last: link.targetTimestamp, elapsed: before + step)
        map.camera = flight.camera(after: clock.elapsed).mkCamera
        if flight.isOver(after: clock.elapsed) {
            stopFlight()
            rest()
        } else if before < MapFlight.duration, clock.elapsed >= MapFlight.duration, case .around(let place) = flight.destination {
            // The map never rests while it circles a place, but it has arrived.
            rested(place, MapCamera(map.camera).metersAcross(aspect: aspect(of: map)))
        }
    }

    private func stopFlight() {
        link?.invalidate()
        link = nil
        flight = nil
    }

    private func rest() {
        guard let map, !map.bounds.isEmpty else { return }
        rested(Coordinate(map.centerCoordinate), MapCamera(map.camera).metersAcross(aspect: aspect(of: map)))
        startTips()
    }

    /// Whoever touches the map takes over.
    @objc private func touched(_ touch: UIGestureRecognizer) {
        switch touch.state {
        case .began:
            framed = nil
            interrupted = flight?.destination
            stopFlight()
        case .changed:
            // Dragged: the map is no longer about that place.
            interrupted = nil
        default:
            break
        }
    }

    /// On the map itself, not on something that lies on it.
    @objc private func tapped(_ tap: UITapGestureRecognizer) {
        tappedGround()
    }

    // MARK: Tips

    private func startTips() {
        guard showsTips else { return }
        tips.start(
            among: { [weak self] in self?.talkative ?? [] },
            show: { [weak self] in self?.say($0) }
        )
    }

    private func stopTips() {
        tips.stop()
    }

    /// The places on screen with a tip, and room for it above them.
    private var talkative: [Place] {
        guard let map, !map.bounds.isEmpty else { return [] }
        let room = tipRoom(in: map)
        return map.annotations(in: map.visibleMapRect).compactMap { annotation in
            guard
                let pin = annotation as? PlaceAnnotation, !pin.place.recommendations.isEmpty,
                let view = map.view(for: pin) as? PlacePinView, view.cluster == nil, !view.isChosen,
                view.hasRoomForTip(at: map.convert(pin.coordinate, toPointTo: map), in: room)
            else { return nil }
            return pin.place
        }
    }

    private func say(_ tip: MapTip) -> (() -> Void)? {
        guard let map, let pin = pins[tip.placeId], let view = map.view(for: pin) as? PlacePinView else { return nil }
        view.say(words(tip.tip), symbol: tip.tip.kind.symbol, at: map.convert(pin.coordinate, toPointTo: map), in: tipRoom(in: map), reduceMotion: reduceMotion)
        return { [weak self, weak view] in view?.hush(reduceMotion: self?.reduceMotion ?? false) }
    }

    /// The part of the map with nothing over it: below the weather, above what lies along the bottom.
    private func tipRoom(in map: MKMapView) -> CGRect {
        let top = map.safeAreaInsets.top + Spacing.hitMin + 2 * Spacing.gutter
        let bottom = max(coveredBottom, map.safeAreaInsets.bottom)
        return CGRect(
            x: Spacing.gutter, y: top,
            width: max(0, map.bounds.width - 2 * Spacing.gutter), height: max(0, map.bounds.height - top - bottom)
        )
    }

    private func open(_ cluster: MKClusterAnnotation) {
        let points = cluster.memberAnnotations.map { Coordinate($0.coordinate) }
        guard let region = MKCoordinateRegion(around: points, smallestSpan: Self.clusterSpan) else { return }
        perform(MapMove(.show(region), isAnimated: true))
    }
}

// MARK: - MKMapViewDelegate

extension LibraryMapCoordinator: MKMapViewDelegate {

    func mapView(_ map: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {
        switch annotation {
        case let pin as PlaceAnnotation:
            let view = map.dequeueReusableAnnotationView(withIdentifier: PlacePinView.reuseId, for: pin)
            if let view = view as? PlacePinView {
                show(pin, in: view)
                view.isChosen = pin.place.id == selectedId
                view.nameSide = named[pin.place.id]
            }
            return view
        case let cluster as MKClusterAnnotation:
            let view = map.dequeueReusableAnnotationView(withIdentifier: ClusterView.reuseId, for: cluster)
            (view as? ClusterView)?.show(count: cluster.memberAnnotations.count) { [weak self, weak cluster] in
                if let cluster { self?.open(cluster) }
            }
            return view
        case let ring as RingAnnotation:
            let view = map.dequeueReusableAnnotationView(withIdentifier: RingLabelView.reuseId, for: ring)
            (view as? RingLabelView)?.show(minutes: ring.minutes)
            return view
        default:
            return nil
        }
    }

    func mapView(_ map: MKMapView, didAdd views: [MKAnnotationView]) {
        layNamesSoon()
        for view in views {
            switch view.annotation {
            case let pin as PlaceAnnotation:
                guard fresh.remove(pin.place.id) != nil else { continue }
                (view as? PlacePinView)?.land(reduceMotion: reduceMotion)
            case let cluster as MKClusterAnnotation:
                let members = cluster.memberAnnotations.compactMap { ($0 as? PlaceAnnotation)?.place.id }
                let isNew = fresh.isSuperset(of: members)
                fresh.subtract(members)
                if isNew { (view as? ClusterView)?.land(reduceMotion: reduceMotion) }
            case is RingAnnotation:
                (view as? RingLabelView)?.land(reduceMotion: true)
            case is MKUserLocation:
                // The dot says enough.
                view.canShowCallout = false
                view.isEnabled = false
            default:
                break
            }
        }
    }

    func mapView(_ map: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
        let renderer = MKCircleRenderer(overlay: overlay)
        // The washes add up, so the near ground glows more than the far.
        renderer.fillColor = UIColor(AppColor.accent.opacity(0.04))
        renderer.strokeColor = UIColor(AppColor.accent.opacity(0.35))
        renderer.lineWidth = 2.5
        renderer.lineCap = .round
        renderer.lineDashPattern = Self.footsteps
        return renderer
    }

    func mapViewDidChangeVisibleRegion(_ map: MKMapView) {
        stopTips()
        layPinScale()
        layRings()
        if CACurrentMediaTime() - namedAt > Self.namingPause { layNames() }
    }

    func mapView(_ map: MKMapView, regionDidChangeAnimated animated: Bool) {
        layNames()
        if flight == nil { rest() }
    }
}

// MARK: - UIGestureRecognizerDelegate

extension LibraryMapCoordinator: UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ gesture: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool { true }

    func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard gesture is UITapGestureRecognizer else { return true }
        var view = touch.view
        while let next = view, next !== map {
            if next is MKAnnotationView || next is UIControl { return false }
            view = next.superview
        }
        return true
    }
}

private extension CGRect {
    init(around center: CGPoint, size: CGSize) {
        self.init(x: center.x - size.width / 2, y: center.y - size.height / 2, width: size.width, height: size.height)
    }
}

private extension MKAnnotationView {
    static var reuseId: String { String(describing: self) }
}
