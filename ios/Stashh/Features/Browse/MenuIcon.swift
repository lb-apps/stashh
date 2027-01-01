//
//  MenuIcon.swift
//  Stashh
//

import SwiftUI

/// A symbol in its own colour inside a menu. A menu draws every symbol in the tint, whatever its
/// style says; only an image that already carries its colour keeps it.
struct MenuIcon: View {
    let name: String
    let color: Color

    var body: some View {
        if let symbol = UIImage(systemName: name)?.withTintColor(UIColor(color), renderingMode: .alwaysOriginal) {
            Image(uiImage: symbol)
        }
    }
}
