//
//  WidgetLocation.swift
//  StashhWidgets
//

import CoreLocation

/// Where the person is, once, when they let widgets know. Never asks: only the app can.
@MainActor
final class WidgetLocation: NSObject, CLLocationManagerDelegate {
    /// A fix this recent still says what is near.
    private static let freshness: TimeInterval = 10 * 60

    private let manager = CLLocationManager()
    private var waiting: CheckedContinuation<CLLocation?, Never>?

    func current() async -> Coordinate? {
        guard manager.isAuthorizedForWidgetUpdates else { return nil }
        let location = if let last = manager.location, -last.timestamp.timeIntervalSinceNow < Self.freshness {
            last
        } else {
            // An older fix is better than none when a new one does not come.
            await request() ?? manager.location
        }
        return location.map { Coordinate(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude) }
    }

    private func request() async -> CLLocation? {
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        return await withCheckedContinuation { continuation in
            waiting = continuation
            manager.requestLocation()
        }
    }

    private func finish(_ location: CLLocation?) {
        waiting?.resume(returning: location)
        waiting = nil
    }

    // Core Location calls back on the thread the manager was made on: the main one.
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        MainActor.assumeIsolated { finish(locations.last) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        MainActor.assumeIsolated { finish(nil) }
    }
}
