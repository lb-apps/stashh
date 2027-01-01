//
//  ProfileIdentity.swift
//  Stashh
//

import SwiftUI

/// Who you are on Stashh.
struct ProfileIdentity: View {
    let me: Me
    @Environment(LibraryStore.self) private var library
    @Environment(\.dynamicTypeSize) private var typeSize

    @ScaledMetric(relativeTo: .title) private var avatar = 96.0

    /// Saves in one neighbourhood before you are called a regular there.
    private static let regularMinimum = 3

    /// `nil` until Instagram has told Stashh who this is.
    private var name: String? { me.displayName ?? me.instagramUsername.map { "@\($0)" } }

    var body: some View {
        // Beside the largest text sizes the picture would leave no room for the name.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xl)) : AnyLayout(HStackLayout(spacing: Spacing.xl))
        layout {
            ProfilePhotoButton(me: me, size: min(avatar, 128))
            VStack(alignment: .leading, spacing: Spacing.hairline) {
                if let home = library.index.neighbourhoods.first, home.count >= Self.regularMinimum {
                    RegularSticker(district: home.name).padding(.bottom, Spacing.xs)
                }
                if let name {
                    Text(name).textStyle(.title1.weight(.heavy)).foregroundStyle(AppColor.textPrimary).singleLine()
                        .minimumScaleFactor(0.7)
                }
                if me.displayName != nil, let handle = me.instagramUsername {
                    Text(verbatim: "@\(handle)").textStyle(.body).foregroundStyle(AppColor.textSecondary)
                }
                Text(whereAndSince)
                    .runsWithTheScreen()
                    .textStyle(.caption)
                    .foregroundStyle(AppColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // The sticker lands from outside its frame, and the row clips.
        .padding(Spacing.sm)
    }

    private var whereAndSince: String {
        let joined = String(localized: .profileJoined(me.createdAt.formatted(.dateTime.month(.wide).year())))
        return [library.index.topCity, joined].compactMap(\.self).joined(separator: " · ")
    }
}
