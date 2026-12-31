//
//  CloseButton.swift
//  Stashh
//

import SwiftUI

/// Closes a sheet, in its top corner. Black like the system's own: cobalt is for what the sheet is about.
struct CloseButton: ToolbarContent {
    let action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(role: .close, action: action).tint(AppColor.textPrimary)
        }
    }
}
