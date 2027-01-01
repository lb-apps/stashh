//
//  RemotePhoto.swift
//  Stashh
//

import SwiftUI

/// A photo from its address, filling the frame it is given: grey until it is there.
struct RemotePhoto<Fallback: View>: View {
    let url: URL
    let maxPixels: Int
    /// For a photo that does not come, as without a connection.
    let fallback: Fallback
    @State private var image: UIImage?
    @State private var isMissing = false

    init(url: URL, maxPixels: Int, @ViewBuilder fallback: () -> Fallback) {
        self.url = url
        self.maxPixels = maxPixels
        self.fallback = fallback()
        // Already decoded: on screen in the first frame, with nothing to fade.
        _image = State(initialValue: ImagePipeline.cached(url, maxPixels: maxPixels))
    }

    var body: some View {
        AppColor.fill
            .overlay {
                if isMissing { fallback.transition(.opacity) }
            }
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .accessibilityIgnoresInvertColors()
                        .transition(.opacity)
                }
            }
            .task {
                guard image == nil else { return }
                let loaded = try? await ImagePipeline.shared.image(for: url, maxPixels: maxPixels)
                // Scrolled away before it came: it is asked for again on return.
                guard !Task.isCancelled else { return }
                withAnimation(Motion.fade) {
                    image = loaded
                    isMissing = loaded == nil
                }
            }
    }
}
