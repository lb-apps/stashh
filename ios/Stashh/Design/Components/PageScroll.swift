//
//  PageScroll.swift
//  Stashh
//

import Observation

/// How far a page is scrolled. Apart from the page, so that only what moves with it follows every step.
@MainActor
@Observable
final class PageScroll {
    var offset = 0.0
}
