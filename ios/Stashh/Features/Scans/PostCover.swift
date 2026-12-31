//
//  PostCover.swift
//  Stashh
//

import SwiftUI

/// A post's cover, or a sign for a post without one, as a story.
struct PostCover: View {
    let url: String?

    var body: some View {
        Group {
            if let url = url.flatMap(URL.init(string:)) {
                RemotePhoto(url: url, maxPixels: PlacePhoto.maxPixels(drawnSize: 72)) { PostSign() }.id(url)
            } else {
                PostSign()
            }
        }
        .frame(width: 54, height: 72)
        .clipShape(.rounded(Radius.sm))
        .accessibilityHidden(true)
    }
}
