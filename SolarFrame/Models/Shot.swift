import Foundation

enum ShotStatus: String, Codable, CaseIterable {
    case planned
    case inProgress = "in_progress"
    case done
    case skipped
}

/// Which part of the day's light a shot is meant for. Matches the
/// `targetWindow` keys used in `web/js/shotList.js` / `app.js`.
enum TargetWindow: String, Codable, CaseIterable, Identifiable {
    case anytime
    case morningGoldenHour
    case eveningGoldenHour
    case morningBlueHour
    case eveningBlueHour

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .anytime: return "Anytime"
        case .morningGoldenHour: return "Morning golden hour"
        case .eveningGoldenHour: return "Evening golden hour"
        case .morningBlueHour: return "Morning blue hour"
        case .eveningBlueHour: return "Evening blue hour"
        }
    }
}

struct Shot: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var notes: String
    var lightingStyle: LightingStyle?
    var targetWindow: TargetWindow
    var gear: String
    var status: ShotStatus
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        lightingStyle: LightingStyle? = nil,
        targetWindow: TargetWindow = .anytime,
        gear: String = "",
        status: ShotStatus = .planned,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.lightingStyle = lightingStyle
        self.targetWindow = targetWindow
        self.gear = gear
        self.status = status
        self.createdAt = createdAt
    }
}

// LightingStyle already conforms to RawRepresentable<String> + CaseIterable;
// add Codable so it can sit inside `Shot`.
extension LightingStyle: Codable {}
