//
//  HangingWire.swift
//  Stashh
//

import SwiftUI

struct HangingWire: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.minY + 4))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        }
    }
}
