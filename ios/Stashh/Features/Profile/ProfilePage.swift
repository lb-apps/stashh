//
//  ProfilePage.swift
//  Stashh
//

import SwiftUI

/// Pages that push onto the profile.
enum ProfilePage: Hashable {
    case scans
    case scan(RecognitionSummary)
}
