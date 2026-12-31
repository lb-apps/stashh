//
//  DragDownRecognizer.swift
//  Stashh
//

import SwiftUI

/// A drag on a whole photo that goes more down than sideways: it holds the photo, and letting go
/// closes the gallery. The pager waits until this one has ruled itself out.
final class DragDownRecognizer: UIPanGestureRecognizer, UIGestureRecognizerDelegate {
    init() {
        super.init(target: nil, action: nil)
        maximumNumberOfTouches = 1
        delegate = self
    }

    func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
        // Close up, a drag moves the photo.
        guard let photo = view as? UIScrollView, photo.zoomScale == photo.minimumZoomScale else { return false }
        let velocity = velocity(in: photo.window)
        return velocity.y > abs(velocity.x)
    }

    func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
        other is UIPanGestureRecognizer && other.view is UIScrollView && other.view !== view
    }
}
