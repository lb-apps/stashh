//
//  ImageMemory.swift
//  Stashh
//

import UIKit

/// Decoded images, up to a size in bytes. `NSCache` may be read from any thread, so an image that is
/// here is on screen in the first frame, and it gives way when the system runs short of memory.
final class ImageMemory: Sendable {
    private nonisolated(unsafe) let cache = NSCache<NSString, UIImage>()

    init(megabytes: Int) { cache.totalCostLimit = megabytes * 1024 * 1024 }

    subscript(key: String) -> UIImage? { cache.object(forKey: key as NSString) }

    func store(_ image: UIImage, for key: String) {
        let pixels = image.size.width * image.scale * image.size.height * image.scale
        cache.setObject(image, forKey: key as NSString, cost: Int(pixels) * 4)
    }

    func clear() { cache.removeAllObjects() }
}
