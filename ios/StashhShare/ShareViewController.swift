//
//  ShareViewController.swift
//  StashhShare
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// The share sheet's way in: takes the link that was shared, starts its analysis and leaves.
@objc(ShareViewController)
final class ShareViewController: UIViewController {
    private let model = ShareModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        URLCache.keepNothingOnDisk()
        let host = UIHostingController(rootView: ShareView(model: model) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)

        Task { await model.send(await sharedText()) }
    }

    /// Everything shared that could hold a link: the link itself, a text, the caption beside it.
    private func sharedText() async -> String {
        let items = (extensionContext?.inputItems ?? []).compactMap { $0 as? NSExtensionItem }
        var parts: [String] = []
        for provider in items.flatMap({ $0.attachments ?? [] }) {
            if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                if let url = await provider.load(URL.self) { parts.append(url.absoluteString) }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                if let text = await provider.load(String.self) { parts.append(text) }
            }
        }
        parts += items.compactMap { $0.attributedContentText?.string }
        return parts.joined(separator: "\n")
    }
}

private extension NSItemProvider {
    func load<T: Transferable & Sendable>(_ type: T.Type) async -> T? {
        await withCheckedContinuation { continuation in
            _ = loadTransferable(type: type) { continuation.resume(returning: try? $0.get()) }
        }
    }
}
