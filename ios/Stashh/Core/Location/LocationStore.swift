//
//  LocationStore.swift
//  Stashh
//

import CoreLocation
import Observation
import os

/// Where the person is, for distances and "near you". Asks only when they ask for it, and follows
/// them only while the app is open.
@MainActor
@Observable
final class LocationStore {

    enum Status: Equatable {
        /// Not asked yet.
        case unknown
        case locating
        case granted
        case denied
    }

    private(set) var status: Status = .unknown
    private(set) var coordinate: Coordinate?

    /// Moves smaller than this change no distance worth redrawing.
    private static let significantMove = 40.0
    /// How long an answer waits to learn where the person is.
    private static let patience = Duration.seconds(6)
    /// A fix older than this is where they were, not where they are.
    private static let freshness: TimeInterval = 60

    private var updates: Task<Void, Never>?
    private let analytics: any Analytics

    init(analytics: any Analytics) {
        self.analytics = analytics
        status = Self.status(for: CLLocationManager().authorizationStatus)
    }

    /// Follows the person when they have already said yes. Never prompts.
    func resume() {
        let current = Self.status(for: CLLocationManager().authorizationStatus)
        guard current == .granted else {
            pause()
            status = current
            coordinate = nil
            return
        }
        follow()
    }

    func pause() {
        updates?.cancel()
        updates = nil
    }

    /// Asks for permission. Returns whether it was given.
    func request(from surface: AnalyticsEvent.LocationSurface) async -> Bool {
        let isFirstAnswer = status == .unknown
        status = .locating
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }
        do {
            for try await diagnostic in session.diagnostics {
                if diagnostic.authorizationRequestInProgress { continue }
                let answer = Self.status(for: CLLocationManager().authorizationStatus)
                if answer == .unknown { continue }
                status = answer
                break
            }
        } catch {
            status = Self.status(for: CLLocationManager().authorizationStatus)
        }
        let isGranted = status == .granted
        if isFirstAnswer { analytics.track(.locationPermissionAnswered(isGranted: isGranted, surface: surface)) }
        if isGranted { follow() }
        return isGranted
    }

    var isAllowed: Bool { Self.status(for: CLLocationManager().authorizationStatus) == .granted }

    /// Where the person is now, for an answer given while the app is not open. Never prompts.
    /// What was known before the app went to sleep does not count: they may be in another city.
    func fix() async -> Coordinate? {
        if updates != nil, let coordinate { return coordinate }
        guard isAllowed else { return nil }
        return await withTaskGroup(of: Coordinate?.self) { group in
            group.addTask { await self.nextFix() }
            group.addTask {
                try? await Task.sleep(for: Self.patience)
                return nil
            }
            defer { group.cancelAll() }
            return await group.next() ?? nil
        }
    }

    private func nextFix() async -> Coordinate? {
        do {
            for try await update in CLLocationUpdate.liveUpdates(.default) {
                receive(update)
                if status == .denied { return nil }
                if let location = update.location, -location.timestamp.timeIntervalSinceNow < Self.freshness {
                    return coordinate
                }
            }
        } catch {
            Log.location.error("No location for an answer: \(error, privacy: .public)")
        }
        return nil
    }

    private func follow() {
        guard updates == nil else { return }
        status = coordinate == nil ? .locating : .granted
        updates = Task { [weak self] in
            do {
                for try await update in CLLocationUpdate.liveUpdates(.default) {
                    guard let self, !Task.isCancelled else { return }
                    receive(update)
                }
            } catch {
                // Paused: whoever follows now is not this task's to forget.
                guard !Task.isCancelled else { return }
                self?.updates = nil
            }
        }
    }

    private func receive(_ update: CLLocationUpdate) {
        if update.authorizationDenied || update.authorizationDeniedGlobally {
            status = .denied
            coordinate = nil
            return
        }
        guard let location = update.location else { return }
        let next = Coordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        if status != .granted { status = .granted }
        if let coordinate, coordinate.distance(to: next) < Self.significantMove { return }
        coordinate = next
    }

    private static func status(for authorization: CLAuthorizationStatus) -> Status {
        switch authorization {
        case .authorizedAlways, .authorizedWhenInUse: .granted
        case .denied, .restricted: .denied
        case .notDetermined: .unknown
        @unknown default: .unknown
        }
    }
}
