//
//  ScansContent.swift
//  Stashh
//

import SwiftUI

struct ScansContent: View {
    let model: ScansModel

    var body: some View {
        switch model.phase {
        case .loading:
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(let isOffline):
            LoadFailedView(isOffline: isOffline) { await model.load() }
        case .ready(let scans) where scans.isEmpty:
            EmptyLibraryView()
        case .ready(let scans):
            List(scans) { scan in
                if scan.placeCount > 0 {
                    NavigationLink(value: ProfilePage.scan(scan)) { ScanRow(scan: scan) }
                } else {
                    ScanRow(scan: scan)
                }
            }
            .formBackground()
            .refreshable { await model.load() }
            .animation(Motion.soft, value: scans)
        }
    }
}
