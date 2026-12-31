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
