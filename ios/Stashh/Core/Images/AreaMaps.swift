//
//  AreaMaps.swift
//  Stashh
//

import MapKit
import UIKit

/// Still maps of neighbourhoods and cities, drawn once by MapKit and kept while the app runs.
actor AreaMaps {

    static let shared = AreaMaps()

    private nonisolated(unsafe) static let cache = NSCache<NSString, UIImage>()

    enum Sheet: String {
        /// Behind a neighbourhood's name on its card: square, so it is drawn once whatever screen shows it.
        ///
        /// MapKit has no way to leave its own labels out, and the cards write the name themselves. So it
        /// is drawn several times larger than it is shown: the streets, parks and sea stay, and the
        /// labels become too small to read.
        case neighbourhood
        /// Across the top of the profile, with its labels: a phone's width and a little more.
        case city

        fileprivate var drawn: CGSize {
            switch self {
            case .neighbourhood: CGSize(width: 960, height: 960)
            case .city: CGSize(width: 440, height: 300)
            }
        }
        /// `nil` for the screen's own: MapKit turns down any larger one.
        fileprivate var displayScale: CGFloat? { self == .neighbourhood ? 1 : nil }
        /// The size it is kept at, where that is less than it is drawn at.
        fileprivate var kept: CGSize? { self == .neighbourhood ? CGSize(width: 600, height: 600) : nil }
        /// How much ground is in it from side to side, in metres.
        fileprivate var width: Double { self == .city ? 16_000 : 1_600 }
        fileprivate var height: Double { width * drawn.height / drawn.width }
    }

    /// A point further from the middle than this many times the typical distance is a stray.
    private static let stray = 3.0

    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    nonisolated static func cached(_ sheet: Sheet, at center: Coordinate) -> UIImage? {
        cache.object(forKey: key(sheet, center) as NSString)
    }

    func map(_ sheet: Sheet, at center: Coordinate) async -> UIImage? {
        let key = Self.key(sheet, center)
        if let image = Self.cached(sheet, at: center) { return image }
        if let task = inFlight[key] { return await task.value }
        let task = Task { await Self.draw(sheet, center) }
        inFlight[key] = task
        defer { inFlight[key] = nil }
        let image = await task.value
        if let image { Self.cache.setObject(image, forKey: key as NSString) }
        return image
    }

    /// About 11 m: a finer centre would only miss the cache.
    private nonisolated static func key(_ sheet: Sheet, _ center: Coordinate) -> String {
        String(format: "\(sheet.rawValue) %.4f,%.4f", center.latitude, center.longitude)
    }

    private static func draw(_ sheet: Sheet, _ center: Coordinate) async -> UIImage? {
        let options = MKMapSnapshotter.Options()
        options.region = MKCoordinateRegion(
            center: center.clLocation, latitudinalMeters: sheet.height, longitudinalMeters: sheet.width
        )
        options.size = sheet.drawn
        let configuration = MKStandardMapConfiguration()
        configuration.pointOfInterestFilter = .excludingAll
        options.preferredConfiguration = configuration
        options.traitCollection = await MainActor.run {
            UITraitCollection { traits in
                traits.userInterfaceStyle = .light
                traits.displayScale = sheet.displayScale ?? UITraitCollection.current.displayScale
            }
        }
        guard let image = try? await MKMapSnapshotter(options: options).start().image else { return nil }
        guard let kept = sheet.kept else { return image }
        return await image.byPreparingThumbnail(ofSize: kept)
    }

    /// The middle of where the points gather. One far out, such as a place filed under the wrong
    /// district, would otherwise pull the map off the rest; at least half the points always count.
    nonisolated static func center(of points: [Coordinate]) -> Coordinate? {
        guard !points.isEmpty else { return nil }
        let middle = Coordinate(latitude: median(points.map(\.latitude)), longitude: median(points.map(\.longitude)))
        let distances = points.map { $0.distance(to: middle) }
        let limit = stray * median(distances)
        let kept = zip(points, distances).filter { $1 <= limit }.map(\.0)
        guard
            let south = kept.map(\.latitude).min(), let north = kept.map(\.latitude).max(),
            let west = kept.map(\.longitude).min(), let east = kept.map(\.longitude).max()
        else { return middle }
        return Coordinate(latitude: (south + north) / 2, longitude: (west + east) / 2)
    }

    private nonisolated static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }
}
