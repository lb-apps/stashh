//
//  HostingAnnotationView.swift
//  Stashh
//

import MapKit
import SwiftUI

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
