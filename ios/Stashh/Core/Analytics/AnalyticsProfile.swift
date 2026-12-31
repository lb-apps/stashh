//
//  AnalyticsProfile.swift
//  Stashh
//

import Foundation
import Mixpanel
import SwiftUI

struct AnalyticsProfile: Equatable, Sendable {
    var name: String?
    var instagramUsername: String?
    var createdAt: Date?
    var plan: Plan?
}
