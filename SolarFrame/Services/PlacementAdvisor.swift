import Foundation

/// Rule-based camera placement advisor. Ported from
/// `web/js/placementAdvisor.js`'s `PlacementAdvisor`.
///
/// All headings are compass degrees, 0 = N, 90 = E, 180 = S, 270 = W.
enum PlacementAdvisor {

    struct Recommendation {
        let style: LightingStyle
        /// Compass heading(s) FROM the subject TO the camera (i.e. where
        /// the photographer should stand, expressed relative to the
        /// subject's position).
        let cameraHeadingOptions: [Double]
        let shadowFallsToward: Double
        let flareRisk: Bool
        let notes: [String]
    }

    static func normalize(_ angle: Double) -> Double {
        let r = angle.truncatingRemainder(dividingBy: 360)
        return r < 0 ? r + 360 : r
    }

    /// Smallest signed difference a-b, in range (-180, 180].
    static func angleDiff(_ a: Double, _ b: Double) -> Double {
        var d = normalize(a - b)
        if d > 180 { d -= 360 }
        return d
    }

    /// Recommends where the camera should be positioned.
    ///
    /// - Parameters:
    ///   - sun: current sun position (azimuth/elevation).
    ///   - style: desired lighting relationship.
    ///   - subjectFacing: compass heading the subject is facing, if
    ///     fixed (e.g. a building facade). Pass `nil` to treat the
    ///     subject as able to turn and face wherever the camera ends up
    ///     (typical for portraits).
    static func recommend(sun: SolarMath.Position, style: LightingStyle, subjectFacing: Double? = nil) -> Recommendation {
        let offset = style.styleOffset

        let optionA = normalize(sun.azimuth + offset)
        let optionB = normalize(sun.azimuth - offset)

        var options: [Double]
        if offset == 0 || offset == 180 {
            options = [optionA]
        } else {
            options = [optionA, optionB]
        }

        if let facing = subjectFacing {
            options = options
                .map { heading in (heading: heading, error: abs(angleDiff(heading, facing + 180))) }
                .sorted { $0.error < $1.error }
                .map { $0.heading }
        }

        let shadowDirection = normalize(sun.azimuth + 180)

        // Flare risk depends on where the LENS POINTS (the reverse of the
        // heading-from-subject-to-camera), not where the camera stands.
        let shootingDirection = normalize(options[0] - 180)
        let flareRisk = sun.elevation > 0 && abs(angleDiff(shootingDirection, sun.azimuth)) < 30

        return Recommendation(
            style: style,
            cameraHeadingOptions: options,
            shadowFallsToward: shadowDirection,
            flareRisk: flareRisk,
            notes: buildNotes(style: style, sun: sun, flareRisk: flareRisk)
        )
    }

    private static func buildNotes(style: LightingStyle, sun: SolarMath.Position, flareRisk: Bool) -> [String] {
        var notes: [String] = []

        if sun.elevation < 0 {
            notes.append("Sun is below the horizon — this is twilight/blue-hour light, not direct sun. Expect soft, low-contrast lighting and rely on ambient sky color rather than sun direction.")
        } else if sun.elevation < 6 {
            notes.append("Low sun elevation (golden hour) — expect warm color temperature, long shadows, and strong directional light. Great for rim light and texture.")
        } else if sun.elevation > 60 {
            notes.append("High sun elevation — light is harsh and falls mostly downward. Expect strong shadows under eyes/brow on people; consider a diffuser, reflector, or moving to shade.")
        }

        switch style {
        case .frontLit:
            notes.append("Sun behind camera: even, low-contrast light on the subject, but the photographer's own shadow can intrude — watch your foreground.")
        case .sideLit:
            notes.append("Side lighting (~90°) creates strong dimensionality and texture; good for portraits and architecture, but watch for one side falling into deep shadow without a reflector/fill.")
        case .backLitRim:
            notes.append("Sun mostly behind the subject: expect a rim/halo of light on edges (hair, shoulders). Subject's front will be in shadow — use fill flash/reflector or expose for the highlights and let the front go darker for mood.")
        case .silhouette:
            notes.append("Shooting straight into the sun: subject will render as a dark silhouette against a bright sky. Watch for lens flare; a lens hood or hand-blocking helps. Expose for the sky, not the subject.")
        case .softDiffused:
            notes.append("A gentle 45° offset gives soft modeling without harsh shadows — a safe, flattering default when you don't have a strong creative reason to pick another angle.")
        }

        if flareRisk {
            notes.append("Recommended camera heading points close to the sun's azimuth — high lens flare risk. Use a lens hood, or shift slightly off-axis.")
        }

        return notes
    }
}
