//
//  ProfilePicture.swift
//  Stashh
//

import SwiftUI

/// The person's picture in its white ring, with a camera on it while there is none.
struct ProfilePicture: View {
    let me: Me
    let size: CGFloat
    let isChanging: Bool

    var body: some View {
        AccountAvatar(me: me)
            .textStyle(.display1)
            .foregroundStyle(AppColor.textOnAccent)
            .frame(width: size, height: size)
            .background(AppGradient.cobalt.glossy())
            .overlay {
                if isChanging {
                    ZStack {
                        Rectangle().fill(.ultraThinMaterial)
                        ProgressView()
                    }
                    .transition(.opacity)
                }
            }
            .clipShape(.circle)
            .padding(Spacing.xxs)
            .background { Circle().fill(AppColor.white).elevation(.thumb) }
            .overlay(alignment: .bottomTrailing) {
                if me.photoUrl == nil {
                    Image(systemName: "camera.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(AppColor.accent)
                        .padding(Spacing.sm)
                        .background { Circle().fill(AppColor.white).elevation(.thumb) }
                }
            }
            .animation(Motion.fade, value: isChanging)
            .contentShape(.circle)
    }
}
