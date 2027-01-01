//
//  MapTipShow.swift
//  Stashh
//

/// Shows tips over the places, one after the other, for as long as the map is left alone.
@MainActor
final class MapTipShow {
    /// Before the first one: the person is looking, not on their way somewhere.
    private static let stillness = Duration.seconds(2)
    /// Long enough to read one.
    private static let reading = Duration.seconds(4)
    private static let pause = Duration.milliseconds(600)

    private var rounds = MapTipRounds()
    private var task: Task<Void, Never>?
    private var hide: (() -> Void)?

    /// - Parameter show: Puts a tip on the map and gives back what takes it off again.
    func start(among places: @escaping () -> [Place], show: @escaping (MapTip) -> (() -> Void)?) {
        stop()
        task = Task { [weak self] in
            try? await Task.sleep(for: Self.stillness)
            while !Task.isCancelled, let tip = self?.rounds.next(among: places()) {
                self?.hide = show(tip)
                try? await Task.sleep(for: Self.reading)
                guard !Task.isCancelled else { return }
                self?.takeOff()
                try? await Task.sleep(for: Self.pause)
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        takeOff()
    }

    private func takeOff() {
        hide?()
        hide = nil
    }
}
