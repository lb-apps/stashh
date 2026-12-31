//
//  AccountInitial.swift
//  Stashh
//

import SwiftUI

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
