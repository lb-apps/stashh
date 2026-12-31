//
//  PastedText.swift
//  Stashh
//

import CoreTransferable
import SwiftUI

/// A link copied on its own arrives as a URL; one copied with the message around it, as text.
nonisolated struct PastedText: Transferable {
    let text: String

    static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation(importing: { (url: URL) in PastedText(text: url.absoluteString) })
        ProxyRepresentation(importing: { (text: String) in PastedText(text: text) })
    }
}
