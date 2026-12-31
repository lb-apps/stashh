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

    private static let memory = ImageMemory(megabytes: 96)
    private static let diskLimit = 200 * 1024 * 1024

    /// One photo on its way, and how many views wait for it.
    private struct Load {
        let task: Task<UIImage, any Error>
        var waiting = 0
    }

    private let session: URLSession
    private var loads: [String: Load] = [:]

    /// `protocols` stand in for the network in tests.
    init(protocols: [URLProtocol.Type] = []) {
        // URLCache honours the bucket's and Instagram's own cache headers.
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(
            memoryCapacity: 0,
            diskCapacity: Self.diskLimit,
            directory: .cachesDirectory.appending(path: "photos")
        )
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        configuration.timeoutIntervalForRequest = 20
        if !protocols.isEmpty { configuration.protocolClasses = protocols }
        session = URLSession(configuration: configuration)
    }

    // MARK: API

    nonisolated static func cached(_ url: URL, maxPixels: Int) -> UIImage? { memory[key(url, maxPixels)] }

    /// Views that ask for the same photo share one download. It is given up when the last of them is
    /// gone, so after a fast scroll the photos on screen do not queue behind those that passed.
    func image(for url: URL, maxPixels: Int) async throws -> UIImage {
        let key = Self.key(url, maxPixels)
        if let image = Self.memory[key] { return image }

        let task = loads[key]?.task ?? Task { [session] in try await Self.load(url, maxPixels: maxPixels, session: session) }
        loads[key, default: Load(task: task)].waiting += 1
        do {
            let image = try await withTaskCancellationHandler {
                try await task.value
            } onCancel: {
                Task { await self.leave(key, task) }
            }
            if loads[key]?.task == task { loads[key] = nil }
            Self.memory.store(image, for: key)
            return image
        } catch {
            if loads[key]?.task == task { loads[key] = nil }
            throw error
        }
    }

    /// For the next person on this device: nothing of this one's stays, in memory or on disk.
    func clear() {
        loads.values.forEach { $0.task.cancel() }
        loads = [:]
        Self.memory.clear()
        session.configuration.urlCache?.removeAllCachedResponses()
    }

    /// How many views wait for a photo.
    func waiting(for url: URL, maxPixels: Int) -> Int { loads[Self.key(url, maxPixels)]?.waiting ?? 0 }

    private func leave(_ key: String, _ task: Task<UIImage, any Error>) {
        guard var load = loads[key], load.task == task else { return }
        load.waiting -= 1
        if load.waiting > 0 {
            loads[key] = load
        } else {
            loads[key] = nil
            task.cancel()
        }
    }

    // MARK: Private

    private nonisolated static func key(_ url: URL, _ maxPixels: Int) -> String { "\(maxPixels)|\(url.absoluteString)" }

    @concurrent
    private static func load(_ url: URL, maxPixels: Int, session: URLSession) async throws -> UIImage {
        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        // Nobody waits for it any more: not worth decoding.
        try Task.checkCancellation()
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
