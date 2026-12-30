//
//  MapSnapshots.swift
//  Stashh
//

import MapKit
import SwiftUI

/// Small still maps of an area with the person's places on it, drawn once by MapKit and kept while
/// the app runs.
actor MapSnapshots {

    static let shared = MapSnapshots()

    private nonisolated(unsafe) static let cache = NSCache<NSString, UIImage>()
    private static let dotRadius: CGFloat = 5
    private static let dotEdge: CGFloat = 2

    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    nonisolated static func cached(_ spots: [AreaSpot], size: CGSize) -> UIImage? {
        cache.object(forKey: key(spots, size: size) as NSString)
    }

    /// All the spots, on a map drawn for exactly this size.
    func snapshot(of spots: [AreaSpot], size: CGSize) async -> UIImage? {
        let key = Self.key(spots, size: size)
        if let image = Self.cached(spots, size: size) { return image }
        if let task = inFlight[key] { return await task.value }
        let task = Task { await Self.draw(spots, size: size) }
        inFlight[key] = task
        defer { inFlight[key] = nil }
        let image = await task.value
        if let image { Self.cache.setObject(image, forKey: key as NSString) }
        return image
    }

    private nonisolated static func key(_ spots: [AreaSpot], size: CGSize) -> String {
        "\(Int(size.width))x\(Int(size.height));" + spots.map { String(format: "%.4f,%.4f,", $0.location.latitude, $0.location.longitude) + $0.category.rawValue }.joined(separator: ";")
    }

    private static func draw(_ spots: [AreaSpot], size: CGSize) async -> UIImage? {
        guard let region = MKCoordinateRegion(around: spots.map(\.location)) else { return nil }
        let options = MKMapSnapshotter.Options()
        options.region = region
        options.size = size
        let configuration = MKStandardMapConfiguration()
        configuration.pointOfInterestFilter = .excludingAll
        options.preferredConfiguration = configuration
        options.traitCollection = UITraitCollection(userInterfaceStyle: .light)
        guard let snapshot = try? await MKMapSnapshotter(options: options).start() else { return nil }
        return mark(spots, on: snapshot)
    }

    /// Each place as a dot in its category's colour, like the pins of the big map.
    private static func mark(_ spots: [AreaSpot], on snapshot: MKMapSnapshotter.Snapshot) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = snapshot.image.scale
        return UIGraphicsImageRenderer(size: snapshot.image.size, format: format).image { _ in
            snapshot.image.draw(at: .zero)
            for spot in spots {
                let center = snapshot.point(for: spot.location.clLocation)
                dot(at: center, radius: dotRadius + dotEdge, UIColor(AppColor.white))
                dot(at: center, radius: dotRadius, UIColor(AppColor.pin(spot.category)))
            }
        }
    }

    private static func dot(at center: CGPoint, radius: CGFloat, _ color: UIColor) {
        color.setFill()
        UIBezierPath(arcCenter: center, radius: radius, startAngle: 0, endAngle: 2 * .pi, clockwise: true).fill()
    }
}

extension Coordinate {
    var clLocation: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

extension MKCoordinateRegion {
    /// A few streets: what one place alone is shown with.
    private static let smallestSpan = 0.008

    /// Frames all the points, with room around them.
    init?(around points: [Coordinate]) {
        guard let first = points.first else { return nil }
        var low = first
        var high = first
        for point in points {
            low = Coordinate(latitude: min(low.latitude, point.latitude), longitude: min(low.longitude, point.longitude))
            high = Coordinate(latitude: max(high.latitude, point.latitude), longitude: max(high.longitude, point.longitude))
        }
        self.init(
            center: CLLocationCoordinate2D(
                latitude: (low.latitude + high.latitude) / 2, longitude: (low.longitude + high.longitude) / 2
            ),
            span: MKCoordinateSpan(
                latitudeDelta: max(Self.smallestSpan, (high.latitude - low.latitude) * 1.4),
                longitudeDelta: max(Self.smallestSpan, (high.longitude - low.longitude) * 1.4)
            )
        )
    }
}
