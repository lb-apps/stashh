//
//  PostSign.swift
//  Stashh
//

import SwiftUI

/// Stands in for the cover of a post without one.
struct PostSign: View {
    var body: some View {
        AppColor.fill.overlay {
            Image(systemName: "play.rectangle.fill").font(.title3).foregroundStyle(AppColor.textTertiary)
        }
    }
}
