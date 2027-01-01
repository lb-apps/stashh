//
//  Log.swift
//  Stashh
//

import os

/// One logger per area. Personal data (ids, names, links, codes) is never logged.
enum Log {
    private static let subsystem = "io.littlebigapps.stashh"

    static let auth = Logger(subsystem: subsystem, category: "auth")
    static let library = Logger(subsystem: subsystem, category: "library")
    static let location = Logger(subsystem: subsystem, category: "location")
    static let weather = Logger(subsystem: subsystem, category: "weather")
}
