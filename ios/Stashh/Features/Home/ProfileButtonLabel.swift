//
//  ProfileButtonLabel.swift
//  Stashh
//

import SwiftUI

/// The person's initial; the system's figure until their name is known.
struct ProfileButtonLabel: View {
    @Environment(AccountStore.self) private var account

    /// As large as the bar's glass buttons.
    private let size: CGFloat = 44

    var body: some View {
        if account.me?.photoUrl != nil {
            AccountAvatar(me: account.me).frame(width: size, height: size).clipShape(.circle)
        } else {
            AccountInitial(me: account.me).font(.headline.weight(.heavy))
        }
    }
}
