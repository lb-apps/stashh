//
//  MapAnnotations.swift
//  Stashh
//

import MapKit
import Observation
import SwiftUI

// MARK: - Annotations

/// A place on the map.
final class PlaceAnnotation: NSObject, MKAnnotation {
    var place: Place
    /// MapKit moves the pin when this changes.
    @objc dynamic var coordinate: CLLocationCoordinate2D

    init(place: Place, at location: Coordinate) {
        self.place = place
        coordinate = location.clLocation
    }
}

/// Where a walking circle's label sits: on its northern edge.
final class RingAnnotation: NSObject, MKAnnotation {
    let minutes: Int
    let coordinate: CLLocationCoordinate2D

    init(minutes: Int, around here: Coordinate) {
        self.minutes = minutes
        coordinate = here.north(by: WalkingRings.radius(minutes: minutes)).clLocation
    }
}

// MARK: - HostingAnnotationView

/// An annotation drawn by SwiftUI. MapKit goes by the view's bounds to tell what runs into it, and
/// they are smaller than the drawing: pins may overlap a little before they merge, so a group comes
/// apart from further out. Fingers get the whole of it.
///
/// To VoiceOver the annotation itself is the element, as on every Apple map, so it carries the name
/// and does what a tap does.
class HostingAnnotationView: MKAnnotationView {
    /// How much of the drawing's width counts when MapKit looks for what runs into it.
    private static let footprint = 0.6

    var open: () -> Void = {}
    private var hosted: UIView?

    /// How wide it is drawn.
    var diameter: CGFloat {
        get { bounds.width / Self.footprint }
        set { bounds.size = CGSize(width: newValue * Self.footprint, height: newValue * Self.footprint) }
    }

    func host(_ content: some View) {
        let hosted = UIHostingConfiguration { content }.margins(.all, 0).makeContentView()
        hosted.backgroundColor = .clear
        hosted.bounds.size = hosted.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        addSubview(hosted)
        self.hosted = hosted
        // The button inside answers taps; MapKit's own selection stays out of the way.
        isEnabled = false
        displayPriority = .required
        collisionMode = .circle
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        hosted?.center = CGPoint(x: bounds.midX, y: bounds.midY)
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        isUserInteractionEnabled && hosted?.frame.contains(point) == true
    }

    override var isAccessibilityElement: Bool {
        // What a cluster stands for is not on screen.
        get { isUserInteractionEnabled && cluster == nil }
        set {}
    }

    override var accessibilityFrame: CGRect {
        get {
            let edge = (bounds.width - diameter) / 2
            return UIAccessibility.convertToScreenCoordinates(bounds.insetBy(dx: edge, dy: edge), in: self)
        }
        set {}
    }

    override var accessibilityTraits: UIAccessibilityTraits {
        get { .button }
        set {}
    }

    override func accessibilityActivate() -> Bool {
        open()
        return true
    }

    /// Springs up where it lands.
    func land(reduceMotion: Bool) {
        guard let hosted else { return }
        hosted.alpha = 0
        if reduceMotion {
            UIView.animate(withDuration: Motion.fadeDuration) { hosted.alpha = 1 }
        } else {
            hosted.transform = CGAffineTransform(scaleX: 0.3, y: 0.3)
            UIView.animate(springDuration: Motion.popDuration, bounce: Motion.popBounce) {
                hosted.alpha = 1
                hosted.transform = .identity
            }
        }
    }
}

// MARK: - PlacePinView

final class PlacePinView: HostingAnnotationView {
    static let clusteringIdentifier = "place"

    private let pin = Pin()

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        host(PinButton(pin: pin) { [weak self] in self?.open() })
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Made in code only") }

    var isChosen: Bool {
        get { pin.isSelected }
        set {
            pin.isSelected = newValue
            // The selected place stands on its own whatever is beside it, and over all of them.
            clusteringIdentifier = newValue ? nil : Self.clusteringIdentifier
            zPriority = newValue ? .max : .defaultUnselected
        }
    }

    /// The side its name is written on, where there is room for it.
    var nameSide: HorizontalEdge? {
        get { pin.nameSide }
        set { if pin.nameSide != newValue { pin.nameSide = newValue } }
    }

    func show(_ place: Place, scale: Double, open: @escaping () -> Void) {
        if pin.place != place { pin.place = place }
        accessibilityLabel = place.name
        self.open = open
        self.scale = scale
    }

    var scale: Double {
        get { pin.scale }
        set {
            pin.scale = newValue
            diameter = MapPinView.diameter * newValue
        }
    }

    @MainActor
    @Observable
    fileprivate final class Pin {
        var place: Place?
        var isSelected = false
        var nameSide: HorizontalEdge?
        var scale = 1.0
    }

    private struct PinButton: View {
        let pin: Pin
        let open: () -> Void

        var body: some View {
            Button(action: open) {
                MapPinView(
                    category: pin.place?.categoryGroup ?? .other,
                    name: pin.place?.name,
                    isSelected: pin.isSelected,
                    nameSide: pin.nameSide,
                    scale: pin.scale
                )
                .animation(Motion.pop, value: pin.isSelected)
                .animation(Motion.fade, value: pin.nameSide)
                .contentShape(.circle)
            }
            .buttonStyle(.pressableTight)
        }
    }
}

// MARK: - ClusterView

/// What MapKit shows for pins that ran into each other.
final class ClusterView: HostingAnnotationView {
    private let group = Group()

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        host(ClusterButton(group: group) { [weak self] in self?.open() })
        diameter = ClusterPinView.diameter
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Made in code only") }

    func show(count: Int, open: @escaping () -> Void) {
        if group.count != count { group.count = count }
        accessibilityLabel = String(localized: .mapCluster(count))
        self.open = open
    }

    @MainActor
    @Observable
    fileprivate final class Group {
        var count = 0
    }

    private struct ClusterButton: View {
        let group: Group
        let open: () -> Void

        var body: some View {
            Button(action: open) {
                ClusterPinView(count: group.count).contentShape(.circle)
            }
            .buttonStyle(.pressableTight)
        }
    }
}

// MARK: - RingLabelView

final class RingLabelView: HostingAnnotationView {
    /// About what the capsule takes; the view itself is as wide as any label gets.
    static let drawnSize = CGSize(width: 72, height: 24)

    private let label = Label()

    override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        host(RingLabel(label: label))
        isUserInteractionEnabled = false
        // Under every pin.
        zPriority = .min
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("Made in code only") }

    func show(minutes: Int) { label.minutes = minutes }

    @MainActor
    @Observable
    fileprivate final class Label {
        var minutes = 1
    }

    /// How long the walk to a circle around the person is.
    private struct RingLabel: View {
        let label: Label

        var body: some View {
            HStack(spacing: Spacing.xxs) {
                Image(systemName: "figure.walk").imageScale(.small)
                Text(.mapWalkMinutes(label.minutes))
            }
            .textStyle(.numeralCaption)
            .foregroundStyle(AppColor.accent)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xxs)
            .background(AppColor.surfaceCard, in: .capsule)
            .elevation(.thumb)
            // The circles do not grow with the text, so larger labels would touch.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            // As wide as any label gets, so the view's size never changes.
            .fixedSize()
            .frame(width: Spacing.hitMin * 3)
            .accessibilityHidden(true)
        }
    }
}
