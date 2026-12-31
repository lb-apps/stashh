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
