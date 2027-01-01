//
//  MapTipRoundsTests.swift
//  StashhTests
//

import Testing
@testable import Stashh

@Suite("Tips on the map")
struct MapTipRoundsTests {
    private func place(_ id: String, tips: String...) -> Place {
        .fixture(id: id, tips: tips.map { VenueRecommendation(summary: $0, kind: .dish) })
    }

    @Test("Every place has its turn before one has a second, and none has two in a row")
    func turns() {
        let places = [place("a", tips: "1"), place("b", tips: "2", "3"), place("c", tips: "4")]
        var rounds = MapTipRounds()
        let said = (0..<30).compactMap { _ in rounds.next(among: places)?.placeId }
        #expect(said.count == 30)
        #expect(zip(said, said.dropFirst()).allSatisfy { $0 != $1 })
        for start in stride(from: 0, to: 30, by: 3) {
            #expect(Set(said[start..<start + 3]).count == 3)
        }
    }

    @Test("A place says something else the next time, if it has more to say")
    func varies() {
        let places = [place("a", tips: "1", "2")]
        var rounds = MapTipRounds()
        let said = (0..<6).compactMap { _ in rounds.next(among: places)?.tip.summary }
        #expect(said.count == 6)
        #expect(zip(said, said.dropFirst()).allSatisfy { $0 != $1 })
    }

    @Test("One tip alone is said once, not over and over")
    func once() {
        let places = [place("a", tips: "1")]
        var rounds = MapTipRounds()
        #expect(rounds.next(among: places)?.tip.summary == "1")
        #expect(rounds.next(among: places) == nil)
    }

    @Test("Places without tips have no turn")
    func silent() {
        var rounds = MapTipRounds()
        #expect(rounds.next(among: [place("a")]) == nil)
        #expect(rounds.next(among: []) == nil)
    }
}
