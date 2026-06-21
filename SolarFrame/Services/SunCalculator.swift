import Foundation

/// Public-facing solar calculator, mirroring `web/js/sunCalc.js`'s
/// `SunCalculator`. Wraps `SolarMath` and adds the day-level report
/// (sunrise/sunset, golden hour, blue hour) and a human-readable light
/// label.
enum SunCalculator {

    struct Window {
        let start: Date?
        let end: Date?
    }

    struct DayReport {
        let sunrise: Date?
        let sunset: Date?
        let civilDawn: Date?
        let civilDusk: Date?
        let morningGoldenHour: Window
        let eveningGoldenHour: Window
        let morningBlueHour: Window
        let eveningBlueHour: Window
    }

    enum Thresholds {
        static let sunriseSunset = -0.833 // standard, accounts for refraction + sun radius
        static let civilTwilight = -6.0
        static let goldenHourUpper = 6.0 // golden hour: sun between -4° and +6°
        static let goldenHourLower = -4.0
        static let blueHourUpper = -4.0 // blue hour: sun between -6° and -4°
        static let blueHourLower = -6.0
    }

    static func currentPosition(date: Date, latitude: Double, longitude: Double) -> SolarMath.Position {
        SolarMath.position(date: date, latitude: latitude, longitude: longitude)
    }

    static func dayReport(date: Date, latitude: Double, longitude: Double) -> DayReport {
        let sunriseSunset = SolarMath.crossings(date: date, latitude: latitude, longitude: longitude, targetElevation: Thresholds.sunriseSunset)
        let civil = SolarMath.crossings(date: date, latitude: latitude, longitude: longitude, targetElevation: Thresholds.civilTwilight)
        let goldenUpper = SolarMath.crossings(date: date, latitude: latitude, longitude: longitude, targetElevation: Thresholds.goldenHourUpper)

        return DayReport(
            sunrise: sunriseSunset.rise,
            sunset: sunriseSunset.set,
            civilDawn: civil.rise,
            civilDusk: civil.set,
            morningGoldenHour: Window(start: sunriseSunset.rise, end: goldenUpper.rise),
            eveningGoldenHour: Window(start: goldenUpper.set, end: sunriseSunset.set),
            morningBlueHour: Window(start: civil.rise, end: sunriseSunset.rise),
            eveningBlueHour: Window(start: sunriseSunset.set, end: civil.set)
        )
    }

    /// Human-readable label for the current light, given elevation.
    static func lightLabel(elevation: Double) -> String {
        if elevation > Thresholds.goldenHourUpper { return "Daylight" }
        if elevation > Thresholds.goldenHourLower { return "Golden Hour" }
        if elevation > Thresholds.blueHourLower { return "Blue Hour" }
        if elevation > Thresholds.civilTwilight { return "Civil Twilight" }
        return "Night"
    }
}
