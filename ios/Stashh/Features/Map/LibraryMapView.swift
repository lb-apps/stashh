//
//  LibraryMapView.swift
//  Stashh
//

import MapKit
import SwiftUI

/// Says when it has a size: until then there is nothing to fit a region into.
final class LibraryMapView: MKMapView {
    var sized: (() -> Void)?

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !bounds.isEmpty, let sized else { return }
        self.sized = nil
        sized()
    }
}
