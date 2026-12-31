//
//  AccountPhoto.swift
//  Stashh
//

import UIKit

extension Me {
    var photo: URL? { photoUrl.flatMap(URL.init(string:)) }
}

/// The photo a person gives their account.
enum AccountPhoto {
    /// What it is decoded to wherever it is drawn, so one image in memory serves them all: the
    /// profile's circle at its largest, on a three-pixel screen.
    static let pixels = 384

    /// The longest side sent: the backend keeps a 640 px square cut from the middle.
    private static let uploadPixels = 1600

    /// A picked photo as sent: reduced, upright, and without what the camera wrote into it.
    @concurrent
    static func jpeg(from picked: Data) async throws -> Data {
        let image = try ImagePipeline.decode(picked, maxPixels: uploadPixels)
        guard let jpeg = image.jpegData(compressionQuality: 0.88) else { throw URLError(.cannotDecodeContentData) }
        return jpeg
    }
}
