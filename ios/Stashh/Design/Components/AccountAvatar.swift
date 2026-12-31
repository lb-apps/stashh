//
//  AccountAvatar.swift
//  Stashh
//

import SwiftUI

/// The person: their photo, else their initial. Fills the circle it is given.
struct AccountAvatar: View {
    let me: Me?

    var body: some View {
        if let photo = me?.photo {
            RemotePhoto(url: photo, maxPixels: AccountPhoto.pixels) { AccountInitial(me: me) }
                // Another address is another photo.
                .id(photo)
        } else {
            AccountInitial(me: me)
        }
    }
}

/// The first letter of their name, or a figure while Stashh has no name for them.
struct AccountInitial: View {
    let me: Me?

    var body: some View {
        if let initial = (me?.displayName ?? me?.instagramUsername)?.first {
            Text(verbatim: String(initial).uppercased())
        } else {
            Image(systemName: "person.fill")
        }
    }
}
