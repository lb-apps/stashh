//
//  LibraryMapView.swift
//  Stashh
//

import MapKit
import SwiftUI

/// Says when it has a size: until then there is nothing to fit a region into. And when the bars over it
/// have taken their place, which on a pushed page is later.
final class LibraryMapView: MKMapView {
    var sized: (() -> Void)?
    var barsMoved: (() -> Void)?

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !bounds.isEmpty, let sized else { return }
        self.sized = nil
        sized()
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        barsMoved?()
    }
}
