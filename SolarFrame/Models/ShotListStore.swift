import Foundation
import Combine

/// Observable shot-list store, mirroring `web/js/shotList.js`'s
/// `ShotList`. Persists to `UserDefaults` as JSON so the list survives
/// app restarts on-site without needing a backend.
final class ShotListStore: ObservableObject {

    @Published private(set) var shots: [Shot] = []

    private let storageKey = "solarframe.shotlist.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func add(title: String, notes: String = "", lightingStyle: LightingStyle? = nil, targetWindow: TargetWindow = .anytime, gear: String = "") {
        let shot = Shot(title: title, notes: notes, lightingStyle: lightingStyle, targetWindow: targetWindow, gear: gear)
        shots.append(shot)
        save()
    }

    func update(id: UUID, _ mutate: (inout Shot) -> Void) {
        guard let idx = shots.firstIndex(where: { $0.id == id }) else { return }
        mutate(&shots[idx])
        save()
    }

    func remove(id: UUID) {
        shots.removeAll { $0.id == id }
        save()
    }

    func setStatus(id: UUID, status: ShotStatus) {
        update(id: id) { $0.status = status }
    }

    /// Shots that are still planned and either match the current light
    /// window, are tagged "anytime", or have no window tag at all.
    func shotsDueNow(currentWindow: TargetWindow) -> [Shot] {
        shots.filter { $0.status == .planned && ($0.targetWindow == currentWindow || $0.targetWindow == .anytime) }
    }

    var summary: [ShotStatus: Int] {
        Dictionary(grouping: shots, by: { $0.status }).mapValues { $0.count }
    }

    // MARK: - Persistence

    private func save() {
        guard let data = try? JSONEncoder.solarFrame.encode(shots) else { return }
        defaults.set(data, forKey: storageKey)
    }

    private func load() {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder.solarFrame.decode([Shot].self, from: data) else { return }
        shots = decoded
    }
}

extension JSONEncoder {
    static let solarFrame: JSONEncoder = {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        return enc
    }()
}

extension JSONDecoder {
    static let solarFrame: JSONDecoder = {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return dec
    }()
}
