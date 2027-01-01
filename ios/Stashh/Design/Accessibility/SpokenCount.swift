//
//  SpokenCount.swift
//  Stashh
//

import Foundation

extension [Place] {
    /// For VoiceOver only: on screen the places themselves say it.
    var spokenCount: String {
        String(localized: isEmpty ? .filterNothingMatches : .commonPlaces(count))
    }
}
