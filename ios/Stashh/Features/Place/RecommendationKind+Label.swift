//
//  RecommendationKind+Label.swift
//  Stashh
//

import Foundation

extension RecommendationKind {
    var symbol: String {
        switch self {
        case .dish: "fork.knife"
        case .drink: "cup.and.saucer.fill"
        case .cocktail: "wineglass.fill"
        case .dessert: "birthday.cake.fill"
        case .activity: "figure.walk"
        case .ordering: "list.bullet.clipboard.fill"
        case .timing: "clock.fill"
        case .general: "lightbulb.fill"
        }
    }

    var label: LocalizedStringResource {
        switch self {
        case .dish: .placeTipDish
        case .drink: .placeTipDrink
        case .cocktail: .placeTipCocktail
        case .dessert: .placeTipDessert
        case .activity: .placeTipActivity
        case .ordering: .placeTipOrdering
        case .timing: .placeTipTiming
        case .general: .placeTipGeneral
        }
    }
}
