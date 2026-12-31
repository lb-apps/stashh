//
//  MapLabelsTests.swift
//  StashhTests
//

import SwiftUI
import Testing
@testable import Stashh

@Suite("Names beside the pins on the map")
struct MapLabelsTests {
    private let screen = CGRect(x: 0, y: 0, width: 400, height: 800)

    /// A 30 pt disc with an 80 pt name.
    private func pin(_ id: String, x: CGFloat, y: CGFloat, disc: CGFloat = 30) -> MapLabels.Pin {
        MapLabels.Pin(
            id: id,
            disc: CGRect(x: x - disc / 2, y: y - disc / 2, width: disc, height: disc),
            name: CGSize(width: 80, height: 28)
        )
    }

    private func fitting(
        _ pins: [MapLabels.Pin], around obstacles: [CGRect] = [], isMirrored: Bool = false, shown: [String: HorizontalEdge] = [:]
    ) -> [String: HorizontalEdge] {
        MapLabels.fitting(pins, around: obstacles, in: screen, isMirrored: isMirrored, shown: shown)
    }

    @Test("Places with room around them have their name after them")
    func room() {
        #expect(fitting([pin("a", x: 50, y: 50), pin("b", x: 50, y: 200)]) == ["a": .trailing, "b": .trailing])
    }

    @Test("Where the screen ends the name goes to the other side, in either direction of writing")
    func screenEdge() {
        #expect(fitting([pin("a", x: 350, y: 50)]) == ["a": .leading])
        #expect(fitting([pin("a", x: 350, y: 50)], isMirrored: true) == ["a": .trailing])
        #expect(fitting([pin("a", x: 50, y: 50)], isMirrored: true) == ["a": .leading])
    }

    @Test("A name never covers another pin or a cluster")
    func inTheWay() {
        #expect(fitting([pin("a", x: 150, y: 50), pin("b", x: 220, y: 50)]) == ["a": .leading, "b": .trailing])
        #expect(fitting([pin("a", x: 50, y: 50), pin("b", x: 120, y: 50)]) == ["b": .trailing])
        #expect(fitting([pin("a", x: 50, y: 50)], around: [CGRect(x: 100, y: 30, width: 40, height: 40)]).isEmpty)
    }

    @Test("Of two names that would touch, the one on screen stays where it is")
    func stays() {
        let pins = [pin("a", x: 40, y: 50, disc: 4), pin("b", x: 41, y: 70, disc: 4)]
        // Left of either there is only the edge of the screen.
        #expect(fitting(pins) == ["a": .trailing])
        #expect(fitting(pins, shown: ["b": .trailing]) == ["b": .trailing])
        #expect(fitting([pin("c", x: 200, y: 50)], shown: ["c": .leading]) == ["c": .leading])
    }

    @Test("A pin without a name gets no side")
    func nameless() {
        #expect(fitting([MapLabels.Pin(id: "chosen", disc: .zero, name: nil)]).isEmpty)
    }
}
