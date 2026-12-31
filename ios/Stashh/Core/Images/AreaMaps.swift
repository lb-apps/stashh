//
//  AreaMaps.swift
//  Stashh
//

import MapKit
import UIKit

/// Small still maps of neighbourhoods, drawn once by MapKit and kept while the app runs.
///
/// MapKit has no way to leave its own labels out, and the cards write the name themselves. So a map
/// is drawn several times larger than it is shown: the streets, parks and sea stay, and the labels
/// become too small to read.
actor AreaMaps {

    static let shared = AreaMaps()

    private nonisolated(unsafe) static let cache = NSCache<NSString, UIImage>()

    /// Width by height, for every card, so an area is drawn once whatever screen shows it.
    static let shape: CGFloat = 16 / 10
    private static let drawn = CGSize(width: 1_200, height: 750)
    private static let kept = CGSize(width: 720, height: 450)
    /// How much of the neighbourhood is in it, from side to side, in metres.
    private static let width = 2_000.0
    /// A point further from the middle than this many times the typical distance is a stray.
    private static let stray = 3.0

    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    nonisolated static func cached(at center: Coordinate) -> UIImage? {
        cache.object(forKey: key(center) as NSString)
    }

    func map(at center: Coordinate) async -> UIImage? {
        let key = Self.key(center)
        if let image = Self.cached(at: center) { return image }
        if let task = inFlight[key] { return await task.value }
        let task = Task { await Self.draw(center) }
        inFlight[key] = task
        defer { inFlight[key] = nil }
        let image = await task.value
        if let image { Self.cache.setObject(image, forKey: key as NSString) }
        return image
    }

    /// About 11 m: a finer centre would only miss the cache.
    private nonisolated static func key(_ center: Coordinate) -> String {
        String(format: "%.4f,%.4f", center.latitude, center.longitude)
    }

    private static func draw(_ center: Coordinate) async -> UIImage? {
        let options = MKMapSnapshotter.Options()
        options.region = MKCoordinateRegion(
            center: center.clLocation, latitudinalMeters: width / shape, longitudinalMeters: width
        )
        options.size = drawn
        let configuration = MKStandardMapConfiguration()
        configuration.pointOfInterestFilter = .excludingAll
        options.preferredConfiguration = configuration
        options.traitCollection = await MainActor.run {
            UITraitCollection { traits in
                traits.userInterfaceStyle = .light
                traits.displayScale = 1
            }
        }
        let snapshot = try? await MKMapSnapshotter(options: options).start()
        return await snapshot?.image.byPreparingThumbnail(ofSize: kept)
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
