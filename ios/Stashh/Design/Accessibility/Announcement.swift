//
//  Announcement.swift
//  Stashh
//

import SwiftUI

extension View {
    /// Tells VoiceOver what changed on screen away from where it is, once `trigger` has stayed the
    /// same for a moment: a word being typed is one change.
    func announces(_ message: String?, on trigger: some Equatable) -> some View {
        task(id: trigger) {
            guard let message, (try? await Task.sleep(for: .milliseconds(800))) != nil else { return }
            AccessibilityNotification.Announcement(message).post()
        }
    }
}
