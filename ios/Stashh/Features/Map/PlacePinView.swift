//
//  PlacePinView.swift
//  Stashh
//

import MapKit
import Observation
import SwiftUI

final class PlacePinView: HostingAnnotationView {
    static let clusteringIdentifier = "place"

    private let pin = Pin()
    private var bubble: UIView?
    /// The least a bubble needs above the pin; most tips are two lines.
    private static let tipHeight: CGFloat = 72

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

    // MARK: Tip

    private var tailEnd: CGFloat { diameter / 2 + Spacing.hairline }

    /// - Parameters:
    ///   - center: The pin's middle on the map.
    ///   - room: Where on the map a bubble may be.
    func hasRoomForTip(at center: CGPoint, in room: CGRect) -> Bool {
        let corner = TipBubbleShape.radius + TipBubbleShape.tail.width / 2
        return center.x >= room.minX + corner && center.x <= room.maxX - corner
            && center.y - tailEnd - Self.tipHeight >= room.minY && center.y <= room.maxY
    }

    func say(_ text: String, symbol: String, at center: CGPoint, in room: CGRect, reduceMotion: Bool) {
        bubble?.removeFromSuperview()
        let category = pin.place?.categoryGroup ?? .other
        let size = UIHostingController(rootView: TipBubble(text: text, symbol: symbol, category: category))
            .sizeThatFits(in: CGSize(width: min(TipBubble.maxWidth, room.width), height: .greatestFiniteMagnitude))
        let left = min(max(center.x - size.width / 2, room.minX), room.maxX - size.width)
        let tailX = center.x - left
        let bubble = UIHostingConfiguration {
            TipBubble(text: text, symbol: symbol, category: category, tailX: tailX) { [weak self] in self?.open() }
        }
        .margins(.all, 0)
        .makeContentView()
        bubble.backgroundColor = .clear
        // To VoiceOver the pin is the place; its tips are in its sheet.
        bubble.accessibilityElementsHidden = true
        bubble.bounds.size = size
        // It grows out of the pin: everything turns on the end of its tail.
        bubble.layer.anchorPoint = CGPoint(x: tailX / size.width, y: 1)
        bubble.center = CGPoint(x: bounds.midX, y: bounds.midY - tailEnd)
        addSubview(bubble)
        self.bubble = bubble
        zPriority = .defaultSelected

        bubble.alpha = 0
        if reduceMotion {
            UIView.animate(withDuration: Motion.fadeDuration, delay: 0, options: .allowUserInteraction) { bubble.alpha = 1 }
        } else {
            bubble.transform = CGAffineTransform(scaleX: 0.3, y: 0.3)
            UIView.animate(
                springDuration: Motion.popDuration, bounce: Motion.popBounce, options: .allowUserInteraction
            ) {
                bubble.alpha = 1
                bubble.transform = .identity
            }
        }
    }

    func hush(reduceMotion: Bool) {
        guard let bubble else { return }
        self.bubble = nil
        if !isChosen { zPriority = .defaultUnselected }
        UIView.animate(withDuration: Motion.fadeDuration) {
            bubble.alpha = 0
            if !reduceMotion { bubble.transform = CGAffineTransform(scaleX: 0.6, y: 0.6) }
        } completion: { _ in
            bubble.removeFromSuperview()
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        bubble?.removeFromSuperview()
        bubble = nil
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        super.point(inside: point, with: event) || bubble?.frame.contains(point) == true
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
