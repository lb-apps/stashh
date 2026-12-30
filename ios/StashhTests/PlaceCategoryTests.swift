//
//  PlaceCategoryTests.swift
//  StashhTests
//

import Testing
import UIKit
@testable import Stashh

struct PlaceCategoryTests {
    /// A misspelt symbol draws nothing, silently.
    @Test(arguments: PlaceCategory.allCases)
    func `every category's symbol is one the system has`(category: PlaceCategory) {
        #expect(UIImage(systemName: category.symbol) != nil)
    }
}
