//
//  WelcomeView.swift
//  Stashh
//

import CoreTransferable
import SwiftUI

/// Signed out: where the link that opens the map comes from, and where to paste it.
struct WelcomeView: View {
    let signIn: SignInModel
    @Environment(\.openURL) private var openURL
    @Environment(\.analytics) private var analytics

    var body: some View {
        ViewThatFits(in: .vertical) {
            VStack(alignment: .leading, spacing: 0) {
                StickerCloud().frame(maxWidth: .infinity, minHeight: Self.cloudHeight, maxHeight: .infinity)
                message
                actions
            }
            .padding(Spacing.section)
            // The largest text sizes: the words and buttons matter more than the art.
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    message
                    actions
                }
                .padding(Spacing.section)
            }
        }
        .foregroundStyle(AppColor.textOnAccent)
        .background(AppGradient.cobalt, ignoresSafeAreaEdges: .all)
        .preferredColorScheme(.dark)
        .animation(Motion.pop, value: signIn.isSigningIn)
        .animation(Motion.pop, value: signIn.failure)
        .sensoryFeedback(.error, trigger: signIn.failure) { $1 != nil }
    }

    private static let cloudHeight: CGFloat = 200

    // MARK: Words

    private var message: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            Text(title).textStyle(.display1).accessibilityAddTraits(.isHeader)
            if !signIn.isSigningIn {
                Text(subtitle).textStyle(.bodyLarge).transition(.opacity)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .contentTransition(.opacity)
    }

    private var title: LocalizedStringResource {
        if signIn.isSigningIn { return .authSigningIn }
        return signIn.failure == .invalidLink ? .authLinkInvalidTitle : .authTitle
    }

    private var subtitle: LocalizedStringResource {
        signIn.failure == .invalidLink ? .authLinkInvalidBody : .authBody
    }

    // MARK: Actions

    private func openInstagram() {
        analytics.track(.instagramCTAClicked(surface: signIn.failure == .invalidLink ? .invalidLink : .signedOut))
        openURL(Instagram.directMessage)
    }

    @ViewBuilder private var actions: some View {
        if signIn.isSigningIn {
            ProgressView()
                .controlSize(.large)
                .tint(AppColor.textOnAccent)
                .frame(maxWidth: .infinity, minHeight: Spacing.giant)
                .padding(.vertical, Spacing.sectionLarge)
                .accessibilityLabel(Text(.authSigningIn))
        } else {
            VStack(spacing: Spacing.xl) {
                Button(action: openInstagram) {
                    Text(.libraryMessageUs)
                        .textStyle(.label)
                        .foregroundStyle(AppColor.accent)
                        .frame(maxWidth: .infinity)
                }
                .accessibilityAddTraits(.isLink)
                .buttonStyle(.glassProminent)
                .tint(AppColor.white)
                .controlSize(.extraLarge)

                Text(pasteHint)
                    .textStyle(.caption)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.sm)
                PasteButton(payloadType: PastedText.self) { items in
                    guard let text = items.first?.text else { return }
                    Task { await signIn.paste(text) }
                }
                .buttonBorderShape(.capsule)
                .tint(AppColor.cobalt700)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, Spacing.sectionLarge)
        }
    }

    private var pasteHint: LocalizedStringResource {
        switch signIn.failure {
        case .notALink: .authNotALink
        case .offline: .authOffline
        case .other: .errorGeneric
        case .invalidLink, nil: .authPasteHint
        }
    }
}

// MARK: - PastedText

/// A link copied on its own arrives as a URL; one copied with the message around it, as text.
nonisolated private struct PastedText: Transferable {
    let text: String

    static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation(importing: { (url: URL) in PastedText(text: url.absoluteString) })
        ProxyRepresentation(importing: { (text: String) in PastedText(text: text) })
    }
}

// MARK: - StickerCloud

/// The kinds of places a map fills with, dropped in one after another and drifting in place.
private struct StickerCloud: View {
    private struct Sticker: Identifiable {
        let category: PlaceCategory
        /// From the middle, as a share of the cloud's size.
        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let tilt: Double
        var id: PlaceCategory { category }
    }

    private static let stickers = [
        Sticker(category: .food, x: -0.02, y: 0.02, width: 116, tilt: -5),
        Sticker(category: .coffee, x: -0.32, y: -0.2, width: 82, tilt: -14),
        Sticker(category: .bar, x: 0.31, y: -0.22, width: 88, tilt: 12),
        Sticker(category: .park, x: -0.33, y: 0.26, width: 70, tilt: 10),
        Sticker(category: .sweets, x: 0.33, y: 0.24, width: 76, tilt: -9),
    ]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isIn = false

    var body: some View {
        GeometryReader { proxy in
            ForEach(Array(Self.stickers.enumerated()), id: \.element.id) { index, sticker in
                CategorySticker(category: sticker.category, width: sticker.width)
                    .rotationEffect(.degrees(sticker.tilt))
                    .phaseAnimator([false, true]) { view, isUp in
                        view.offset(y: reduceMotion ? 0 : isUp ? -5 : 5)
                    } animation: { _ in
                        .easeInOut(duration: 2.4 + Double(index) * 0.3)
                    }
                    .scaleEffect(isIn || reduceMotion ? 1 : 0.4)
                    .opacity(isIn ? 1 : 0)
                    .position(
                        x: proxy.size.width * (0.5 + sticker.x),
                        y: proxy.size.height * (0.5 + sticker.y)
                    )
                    .animation(
                        Motion.respecting(reduceMotion: reduceMotion, Motion.pop).delay(reduceMotion ? 0 : Double(index) * 0.07),
                        value: isIn
                    )
            }
        }
        .accessibilityHidden(true)
        .onAppear { isIn = true }
    }
}

// MARK: - Instagram

/// Stashh on Instagram.
enum Instagram {
    static let directMessage = URL(string: "https://ig.me/m/stashh.me")!
    static let profile = URL(string: "https://www.instagram.com/stashh.me")!
}
