//
//  StarterButton.swift
//  Stashh
//

import SwiftUI

/// Starts something the section is still waiting for: a new list, the person's position.
struct StarterButton: View {
    let title: LocalizedStringResource
    let symbol: String
    var isBusy = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label { Text(title).textStyle(.label).foregroundStyle(AppColor.textPrimary) } icon: {
                if isBusy {
                    ProgressView()
                } else {
                    Image(systemName: symbol).font(.body.bold()).foregroundStyle(AppColor.accent)
                }
            }
        }
        .buttonStyle(.glass)
        .buttonSizing(.flexible)
        .controlSize(.large)
        .disabled(isBusy)
    }
}
