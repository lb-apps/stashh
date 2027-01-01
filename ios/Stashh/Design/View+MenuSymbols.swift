//
//  View+MenuSymbols.swift
//  Stashh
//

import SwiftUI

extension View {
    /// Symbols in a menu as iOS draws them in its own, in the colour of the words. They would take the
    /// app's tint.
    func menuSymbols() -> some View { tint(.primary) }
}
