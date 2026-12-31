//
//  ImagePipeline.swift
//  Stashh
//

import ImageIO
import UIKit

// MARK: - ImagePipeline

/// Loads remote photos at the size they are drawn at: downloaded once, kept on disk, decoded off
/// the main thread to the pixels needed. Scrolling never waits for a decode, and a grid of 1600 px
/// photos costs the memory of its thumbnails.
actor ImagePipeline {

    static let shared = ImagePipeline()

    /// Decoded images; the system empties it under memory pressure. `NSCache` is thread-safe, so a
    /// photo already decoded is on screen in the first frame.
    private nonisolated(unsafe) static let memory: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 96 * 1024 * 1024
        return cache
    }()

    private static let diskLimit = 200 * 1024 * 1024

    private let session: URLSession
    private var inFlight: [String: Task<UIImage, any Error>] = [:]

    init() {
        // URLCache honours the bucket's and Instagram's own cache headers.
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(
            memoryCapacity: 0,
            diskCapacity: Self.diskLimit,
            directory: .cachesDirectory.appending(path: "photos")
        )
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        configuration.timeoutIntervalForRequest = 20
        session = URLSession(configuration: configuration)
    }

    // MARK: API

    nonisolated static func cached(_ url: URL, maxPixels: Int) -> UIImage? {
        memory.object(forKey: key(url, maxPixels) as NSString)
    }

    func image(for url: URL, maxPixels: Int) async throws -> UIImage {
        let key = Self.key(url, maxPixels)
        if let image = Self.memory.object(forKey: key as NSString) { return image }
        if let task = inFlight[key] { return try await task.value }

        // Not tied to the view that asked: a cell scrolled away still fills the cache for its return.
        let task = Task { [session] in try await Self.load(url, maxPixels: maxPixels, session: session) }
        inFlight[key] = task
        defer { inFlight[key] = nil }
        let image = try await task.value
        let cost = Int(image.size.width * image.scale * image.size.height * image.scale) * 4
        Self.memory.setObject(image, forKey: key as NSString, cost: cost)
        return image
    }

    // MARK: Private

    private nonisolated static func key(_ url: URL, _ maxPixels: Int) -> String { "\(maxPixels)|\(url.absoluteString)" }

    @concurrent
    private static func load(_ url: URL, maxPixels: Int, session: URLSession) async throws -> UIImage {
        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        return try decode(data, maxPixels: maxPixels)
    }

    /// A photo at the size it is needed, upright. Slow: never on the main thread.
    nonisolated static func decode(_ data: Data, maxPixels: Int) throws -> UIImage {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            // Decoded here, not on the first draw.
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard
            let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
            let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { throw URLError(.cannotDecodeContentData) }
        return UIImage(cgImage: image)
    }
}
