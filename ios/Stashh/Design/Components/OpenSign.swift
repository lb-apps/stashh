//
//  OpenSign.swift
//  Stashh
//

import SwiftUI

/// The little sign hanging from a nail that says whether a place is open, and until when.
struct OpenSign: View {
    let isOpen: Bool
    let title: LocalizedStringResource
    var detail: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isSwinging = false

    private var ink: Color { isOpen ? AppColor.textOpen : AppColor.textSecondary }

    var body: some View {
        VStack(spacing: -Spacing.hairline) {
            HangingWire()
                .stroke(AppColor.fillStrong, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .overlay(alignment: .top) {
                    Circle().fill(AppColor.fillStrong.glossy()).frame(width: 9, height: 9)
                }
                .frame(width: 84, height: 15)
            VStack(spacing: Spacing.hairline) {
                Text(title).textStyle(TextStyle(
                    size: 20, lineHeight: 22, weight: .black, design: .rounded, tracking: 0.02, scalesWith: .headline
                ))
                if let detail {
                    Text(detail).textStyle(.numeralCaption.weight(.bold)).opacity(0.85)
                }
            }
            .foregroundStyle(ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Spacing.xxl)
            .padding(.vertical, Spacing.sm)
            .background {
                Capsule()
                    .fill((isOpen ? AppGradient.openSign : AppGradient.closedSign).glossy())
                    .elevation(.float)
            }
        }
        // It was just hung up: it swings once and settles.
        .rotationEffect(.degrees(isSwinging ? 0 : 7), anchor: .top)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.9, bounce: 0.6).delay(0.25)) { isSwinging = true }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct HangingWire: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.minY + 4))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        }
    }
}
