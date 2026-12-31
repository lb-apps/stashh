//
//  ClusterView.swift
//  Stashh
//

import MapKit
import Observation
import SwiftUI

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
