//
//  ImagePipelineTests.swift
//  StashhTests
//

import Testing
import UIKit
@testable import Stashh

/// Serves every address with one picture, and counts who was served and who left before.
private final class PictureServer: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    private nonisolated(unsafe) static var started: [URL: Int] = [:]
    private nonisolated(unsafe) static var stopped: [URL: Int] = [:]

    static func requests(for url: URL) -> Int { lock.withLock { started[url] ?? 0 } }
    static func stops(for url: URL) -> Int { lock.withLock { stopped[url] ?? 0 } }

    static let picture: Data = {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 400, height: 200), format: format).pngData { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 400, height: 200))
        }
    }()

    override class func canInit(with request: URLRequest) -> Bool { request.url?.host() == "pictures.test" }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else { return }
        Self.lock.withLock { Self.started[url, default: 0] += 1 }
        // `/never` stays on its way until it is given up.
        guard url.lastPathComponent != "never" else { return }
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: ["Cache-Control": "no-store"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.picture)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {
        guard let url = request.url else { return }
        Self.lock.withLock { Self.stopped[url, default: 0] += 1 }
    }
}

@Suite("Image pipeline")
struct ImagePipelineTests {
    private let pipeline = ImagePipeline(protocols: [PictureServer.self])

    private func address(_ path: String) -> URL { URL(string: "https://pictures.test/\(UUID().uuidString)/\(path)")! }

    @Test("A photo is decoded to the size it is drawn at, and kept")
    func decodes() async throws {
        let url = address("a")
        let image = try await pipeline.image(for: url, maxPixels: 100)
        #expect(image.size == CGSize(width: 100, height: 50))
        #expect(ImagePipeline.cached(url, maxPixels: 100) === image)
        _ = try await pipeline.image(for: url, maxPixels: 100)
        #expect(PictureServer.requests(for: url) == 1)
    }

    @Test("Views asking for one photo at once share its download")
    func shares() async throws {
        let url = address("a")
        try await withThrowingTaskGroup(of: UIImage.self) { group in
            for _ in 0..<20 { group.addTask { try await pipeline.image(for: url, maxPixels: 100) } }
            try await group.waitForAll()
        }
        #expect(PictureServer.requests(for: url) == 1)
    }

    @Test("A download is given up when the last view waiting for it is gone, not before", .timeLimit(.minutes(1)))
    func givesUp() async throws {
        let url = address("never")
        let first = Task { try await pipeline.image(for: url, maxPixels: 100) }
        let second = Task { try await pipeline.image(for: url, maxPixels: 100) }
        while await pipeline.waiting(for: url, maxPixels: 100) < 2 { await Task.yield() }
        first.cancel()
        while await pipeline.waiting(for: url, maxPixels: 100) > 1 { await Task.yield() }
        #expect(PictureServer.stops(for: url) == 0)
        second.cancel()
        await #expect(throws: (any Error).self) { try await second.value }
        #expect(await pipeline.waiting(for: url, maxPixels: 100) == 0)
    }
}
