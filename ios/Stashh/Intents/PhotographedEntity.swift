//
//  PhotographedEntity.swift
//  Stashh
//

import AppIntents
import UIKit

/// A thing the system shows beside its photo. The system loads nothing itself and draws whatever shape
/// it is given, so the photo goes with the entity, as a square.
protocol PhotographedEntity: IndexedEntity where ID == String {
    var photo: URL? { get }
    var thumbnail: Data? { get set }
}

extension PhotographedEntity {
    var image: DisplayRepresentation.Image? { thumbnail.map { .init(data: $0, displayStyle: .circular) } }
}

extension Collection where Element: PhotographedEntity {
    func withThumbnails() async -> [Element] {
        let photos = await withTaskGroup { group in
            for url in Set(compactMap(\.photo)) {
                group.addTask { (url, try? await ImagePipeline.shared.image(for: url, maxPixels: thumbnailPixels).squareThumbnail()) }
            }
            return await group.reduce(into: [URL: Data]()) { $0[$1.0] = $1.1 }
        }
        return map { entity in
            var entity = entity
            entity.thumbnail = entity.photo.flatMap { photos[$0] }
            return entity
        }
    }
}

/// Enough for the short side of a photo to fill the square.
private nonisolated let thumbnailPixels = 320

private extension UIImage {
    /// The middle of the photo, as a JPEG.
    nonisolated func squareThumbnail() -> Data {
        let side: CGFloat = 180
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let scale = side / min(size.width, size.height)
        let drawn = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).jpegData(withCompressionQuality: 0.8) { _ in
            draw(in: CGRect(origin: CGPoint(x: (side - drawn.width) / 2, y: (side - drawn.height) / 2), size: drawn))
        }
    }
}
