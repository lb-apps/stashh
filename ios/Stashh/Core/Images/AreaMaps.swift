//
//  AreaMaps.swift
//  Stashh
//

import MapKit
import UIKit

/// Still maps of neighbourhoods and cities, drawn by MapKit. They are kept on disk for a week: drawing
/// one takes a second and a connection, and home shows several at once.
actor AreaMaps {

    static let shared = AreaMaps()

    private static let memory = ImageMemory(megabytes: 32)
    private static let folder = URL.cachesDirectory.appending(path: "maps", directoryHint: .isDirectory)
    /// Streets change, and Apple's terms allow keeping a map only for a while.
    private static let shelfLife: TimeInterval = 7 * 24 * 60 * 60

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
        /// How much ground is in it from side to side, in metres. A neighbourhood shows a few of its
        /// streets, not all of them.
        fileprivate var width: Double { self == .city ? 16_000 : 600 }
        fileprivate var height: Double { width * drawn.height / drawn.width }
    }

    /// A point further from the middle than this many times the typical distance is a stray.
    private static let stray = 3.0

    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    nonisolated static func cached(_ sheet: Sheet, at center: Coordinate) -> UIImage? {
        memory[key(sheet, center)]
    }

    func map(_ sheet: Sheet, at center: Coordinate) async -> UIImage? {
        let key = Self.key(sheet, center)
        if let image = Self.cached(sheet, at: center) { return image }
        if let task = inFlight[key] { return await task.value }
        let task = Task { await Self.load(sheet, center, key: key) }
        inFlight[key] = task
        defer { inFlight[key] = nil }
        let image = await task.value
        // Cancelled: whoever it was drawn for has left.
        guard let image, !task.isCancelled else { return nil }
        Self.memory.store(image, for: key)
        return image
    }

    /// For the next person on this device: the maps are of where this one goes.
    func clear() {
        inFlight.values.forEach { $0.cancel() }
        inFlight = [:]
        Self.memory.clear()
        try? FileManager.default.removeItem(at: Self.folder)
    }

    @concurrent
    private static func load(_ sheet: Sheet, _ center: Coordinate, key: String) async -> UIImage? {
        let file = folder.appending(path: "\(key).jpg")
        if let kept = kept(at: file) { return kept }
        guard let drawn = await draw(sheet, center), !Task.isCancelled else { return nil }
        if let data = drawn.jpegData(compressionQuality: 0.9) {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? data.write(to: file, options: .atomic)
        }
        return drawn
    }

    /// `nil` when there is none or it is past its shelf life, which removes it.
    private nonisolated static func kept(at file: URL) -> UIImage? {
        guard let written = try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate else { return nil }
        guard written.timeIntervalSinceNow > -shelfLife else {
            try? FileManager.default.removeItem(at: file)
            return nil
        }
        return (try? Data(contentsOf: file)).flatMap(UIImage.init(data:))?.preparingForDisplay()
    }

    /// MapKit writes a map's labels in the app's language.
    private nonisolated static let language = Bundle.main.preferredLocalizations.first ?? "en"

    /// About 11 m: a finer centre would only miss the cache.
    private nonisolated static func key(_ sheet: Sheet, _ center: Coordinate) -> String {
        let degrees = FloatingPointFormatStyle<Double>(locale: Locale(identifier: "en_US_POSIX"))
            .precision(.fractionLength(4)).grouping(.never)
        return "\(sheet.rawValue)_\(Int(sheet.width))m_\(language)_\(center.latitude.formatted(degrees))_\(center.longitude.formatted(degrees))"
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
