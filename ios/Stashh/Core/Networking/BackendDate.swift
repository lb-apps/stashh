//
//  BackendDate.swift
//  Stashh
//

import Foundation

/// Postgres and JavaScript timestamps: ISO 8601 with or without a fraction of any length.
enum BackendDate {
    static func parse(_ string: String) -> Date? {
        (try? Date(string, strategy: .iso8601.year().month().day().time(includingFractionalSeconds: true).timeZone(separator: .colon)))
            ?? (try? Date(string, strategy: .iso8601))
    }
}
