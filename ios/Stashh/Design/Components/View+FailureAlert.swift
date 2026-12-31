//
//  View+FailureAlert.swift
//  Stashh
//

import SwiftUI

private struct FailureAlert: ViewModifier {
    @Binding var failure: APIError?
    let isCovered: Bool

    @State private var isShown = false
    /// Kept apart from `failure`, so the words stay while the alert leaves.
    @State private var message: LocalizedStringResource = .errorGeneric

    func body(content: Content) -> some View {
        content
            .alert(Text(message), isPresented: $isShown) {
                Button(.commonDone) {}
            }
            .onChange(of: failure != nil && !isCovered, initial: true) {
                guard let failure, !isCovered else { return }
                message = failure.userMessage
                isShown = true
            }
            .onChange(of: isShown) { _, isShown in
                if !isShown { failure = nil }
            }
            .sensoryFeedback(.error, trigger: isShown) { _, isShown in isShown }
    }
}

extension View {
    /// Says once that something the person asked for did not work. A page under a sheet leaves it to the
    /// sheet: an alert of its own would close the sheet.
    func alert(for failure: Binding<APIError?>, isCovered: Bool = false) -> some View {
        modifier(FailureAlert(failure: failure, isCovered: isCovered))
    }
}
