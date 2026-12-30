//
//  ZoomTransition.swift
//  Stashh
//
//  A tile or pin grows into the screen it opens. The namespace lives at the root, so a source in
//  any tab can open a sheet presented above them all.
//

import SwiftUI

extension EnvironmentValues {
    @Entry var zoomNamespace: Namespace.ID?
}

private struct ZoomSourceModifier: ViewModifier {
    let id: String
    let radius: CGFloat
    @Environment(\.zoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if let namespace {
            content.matchedTransitionSource(id: id, in: namespace) { source in
                source.clipShape(.rounded(radius))
            }
        } else {
            content
        }
    }
}

private struct ZoomDestinationModifier: ViewModifier {
    let id: String?
    @Environment(\.zoomNamespace) private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if let id, let namespace, !reduceMotion {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            content
        }
    }
}

extension View {
    /// Where a zoom starts. `id` names the place on screen, not the thing: the same place can be on
    /// two rails at once.
    func zoomSource(_ id: String, radius: CGFloat) -> some View {
        modifier(ZoomSourceModifier(id: id, radius: radius))
    }

    /// Grows out of the source with this id; the system's own transition without one.
    func zooms(from id: String?) -> some View {
        modifier(ZoomDestinationModifier(id: id))
    }
}
