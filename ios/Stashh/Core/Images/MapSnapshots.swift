//
//  MapSnapshots.swift
//  Stashh
//

import MapKit

/// Small still maps of an area's streets, drawn once by MapKit and kept while the app runs.
actor MapSnapshots {

    static let shared = MapSnapshots()

    private nonisolated(unsafe) static let cache = NSCache<NSString, UIImage>()
    private static let size = CGSize(width: 220, height: 136)
    /// Street level: about a kilometre and a half across.
    private static let minimumSpan = 1_500.0

    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    nonisolated static func cached(_ points: [Coordinate]) -> UIImage? {
        cache.object(forKey: key(points) as NSString)
    }

    func snapshot(of points: [Coordinate]) async -> UIImage? {
        let key = Self.key(points)
        if let image = Self.cached(points) { return image }
        if let task = inFlight[key] { return await task.value }
        let task = Task { await Self.draw(points) }
        inFlight[key] = task
        defer { inFlight[key] = nil }
        let image = await task.value
        if let image { Self.cache.setObject(image, forKey: key as NSString) }
        return image
    }

    private nonisolated static func key(_ points: [Coordinate]) -> String {
        let center = center(of: points)
        return String(format: "%.4f,%.4f", center.latitude, center.longitude)
    }

    /// The middle place rather than the average, which may be in the sea.
    private nonisolated static func center(of points: [Coordinate]) -> CLLocationCoordinate2D {
        guard !points.isEmpty else { return CLLocationCoordinate2D() }
        let count = Double(points.count)
        let mean = Coordinate(
            latitude: points.reduce(0) { $0 + $1.latitude } / count,
            longitude: points.reduce(0) { $0 + $1.longitude } / count
        )
        let middle = points.min { $0.distance(to: mean) < $1.distance(to: mean) } ?? mean
        return middle.clLocation
    }

    private static func draw(_ points: [Coordinate]) async -> UIImage? {
        let options = MKMapSnapshotter.Options()
        options.region = MKCoordinateRegion(
            center: center(of: points), latitudinalMeters: minimumSpan, longitudinalMeters: minimumSpan
        )
        options.size = size
        let configuration = MKStandardMapConfiguration(emphasisStyle: .muted)
        configuration.pointOfInterestFilter = .excludingAll
        options.preferredConfiguration = configuration
        options.traitCollection = UITraitCollection(userInterfaceStyle: .light)
        return try? await MKMapSnapshotter(options: options).start().image
    }
}

extension Coordinate {
    var clLocation: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
