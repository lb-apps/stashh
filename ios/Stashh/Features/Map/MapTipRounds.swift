//
//  MapTipRounds.swift
//  Stashh
//

/// Whose tip is next: every place on screen has its turn before one has a second, and a place that has
/// several does not say the same one twice in a row.
struct MapTipRounds {
    private var heard: Set<String> = []
    private var last: [String: VenueRecommendation] = [:]
    private var lastPlace: String?

    /// `nil` once there is nothing but what was just said.
    mutating func next(among places: [Place]) -> MapTip? {
        let talkative = places.filter { !$0.recommendations.isEmpty }
        var waiting = talkative.filter { !heard.contains($0.id) }
        if waiting.isEmpty {
            heard = []
            waiting = talkative.filter { $0.id != lastPlace }
            if waiting.isEmpty { waiting = talkative }
        }
        guard let place = waiting.randomElement() else { return nil }
        let isAlone = place.id == lastPlace
        let fresh = place.recommendations.filter { $0 != last[place.id] }
        guard let tip = fresh.randomElement() ?? (isAlone ? nil : last[place.id]) else { return nil }
        heard.insert(place.id)
        last[place.id] = tip
        lastPlace = place.id
        return MapTip(placeId: place.id, tip: tip)
    }
}
