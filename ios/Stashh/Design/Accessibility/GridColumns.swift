//
//  GridColumns.swift
//  Stashh
//

import SwiftUI

extension [GridItem] {
    /// Two columns, and one at accessibility text sizes.
    static func pair(spacing: CGFloat, alignment: Alignment? = nil, at typeSize: DynamicTypeSize) -> [GridItem] {
        Array(repeating: GridItem(spacing: spacing, alignment: alignment), count: typeSize.isAccessibilitySize ? 1 : 2)
    }
}
