import Foundation

/// Desired lighting relationship between sun, subject, and camera.
/// Mirrors `LightingStyle` in `web/js/placementAdvisor.js`.
enum LightingStyle: String, CaseIterable, Identifiable {
    case frontLit = "front_lit" // sun behind camera, full even light on subject
    case sideLit = "side_lit" // sun ~90° to camera-subject axis, dimensional/Rembrandt-style
    case backLitRim = "back_lit_rim" // sun behind subject, rim/halo light
    case silhouette = "silhouette" // shoot straight into the sun
    case softDiffused = "soft_diffused" // gentle 45° offset, safe flattering default

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .frontLit: return "Front-lit"
        case .sideLit: return "Side-lit"
        case .backLitRim: return "Backlit / Rim"
        case .silhouette: return "Silhouette"
        case .softDiffused: return "Soft / Diffused"
        }
    }

    /// Desired angle (degrees) between the camera→subject axis and the
    /// camera→sun axis. 0 = sun directly behind camera (front-lit),
    /// 180 = sun directly behind subject (backlit).
    var styleOffset: Double {
        switch self {
        case .frontLit: return 0
        case .sideLit: return 90
        case .backLitRim: return 160
        case .silhouette: return 180
        case .softDiffused: return 45
        }
    }
}
