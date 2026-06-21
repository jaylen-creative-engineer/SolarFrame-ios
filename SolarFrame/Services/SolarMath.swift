import Foundation

/// Low-level solar position math, ported 1:1 from `web/js/sunCalc.js`
/// (`SolarMath`). See that file for derivation notes — this is the same
/// NOAA/Meeus low-precision solar position algorithm, accurate to
/// roughly ±0.01°.
///
/// Azimuth convention: 0° = true north, clockwise (90° = east, 180° =
/// south, 270° = west) — i.e. a standard compass heading.
enum SolarMath {

    struct Position {
        let elevation: Double // degrees above horizon; negative = below horizon
        let azimuth: Double // compass degrees, 0 = N
        let declination: Double // degrees
    }

    struct Crossings {
        let rise: Date?
        let set: Date?
    }

    // MARK: - Angle helpers

    private static func toRad(_ deg: Double) -> Double { deg * .pi / 180 }
    private static func toDeg(_ rad: Double) -> Double { rad * 180 / .pi }

    private static func julianDay(_ date: Date) -> Double {
        date.timeIntervalSince1970 / 86400.0 + 2440587.5
    }

    private static func julianCentury(_ jd: Double) -> Double {
        (jd - 2451545.0) / 36525.0
    }

    private static func geomMeanLongSun(_ t: Double) -> Double {
        var l = 280.46646 + t * (36000.76983 + t * 0.0003032)
        l = l.truncatingRemainder(dividingBy: 360)
        if l < 0 { l += 360 }
        return l
    }

    private static func geomMeanAnomalySun(_ t: Double) -> Double {
        357.52911 + t * (35999.05029 - 0.0001537 * t)
    }

    private static func eccentricityEarthOrbit(_ t: Double) -> Double {
        0.016708634 - t * (0.000042037 + 0.0000001267 * t)
    }

    private static func sunEqOfCenter(_ t: Double) -> Double {
        let m = geomMeanAnomalySun(t)
        let mRad = toRad(m)
        return sin(mRad) * (1.914602 - t * (0.004817 + 0.000014 * t))
            + sin(2 * mRad) * (0.019993 - 0.000101 * t)
            + sin(3 * mRad) * 0.000289
    }

    private static func sunTrueLong(_ t: Double) -> Double {
        geomMeanLongSun(t) + sunEqOfCenter(t)
    }

    private static func sunApparentLong(_ t: Double) -> Double {
        let o = sunTrueLong(t)
        let omega = 125.04 - 1934.136 * t
        return o - 0.00569 - 0.00478 * sin(toRad(omega))
    }

    private static func meanObliquityOfEcliptic(_ t: Double) -> Double {
        let seconds = 21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))
        return 23 + (26 + seconds / 60) / 60
    }

    private static func obliquityCorrected(_ t: Double) -> Double {
        let e0 = meanObliquityOfEcliptic(t)
        let omega = 125.04 - 1934.136 * t
        return e0 + 0.00256 * cos(toRad(omega))
    }

    private static func sunDeclination(_ t: Double) -> Double {
        let e = obliquityCorrected(t)
        let lambda = sunApparentLong(t)
        let sint = sin(toRad(e)) * sin(toRad(lambda))
        return toDeg(asin(sint))
    }

    /// Equation of time, in minutes.
    private static func equationOfTime(_ t: Double) -> Double {
        let epsilon = obliquityCorrected(t)
        let l0 = geomMeanLongSun(t)
        let e = eccentricityEarthOrbit(t)
        let m = geomMeanAnomalySun(t)

        let y = pow(tan(toRad(epsilon) / 2), 2)

        let sin2l0 = sin(2 * toRad(l0))
        let sinm = sin(toRad(m))
        let cos2l0 = cos(2 * toRad(l0))
        let sin4l0 = sin(4 * toRad(l0))
        let sin2m = sin(2 * toRad(m))

        let eTime = y * sin2l0
            - 2 * e * sinm
            + 4 * e * y * sinm * cos2l0
            - 0.5 * y * y * sin4l0
            - 1.25 * e * e * sin2m

        return toDeg(eTime) * 4
    }

    // MARK: - Public API

    /// Solar elevation/azimuth/declination for a given instant, latitude
    /// (degrees) and longitude (degrees, east positive).
    static func position(date: Date, latitude: Double, longitude: Double) -> Position {
        let jd = julianDay(date)
        let t = julianCentury(jd)

        let eqTime = equationOfTime(t)
        let decl = sunDeclination(t)

        let cal = Calendar(identifier: .gregorian)
        var utcCal = cal
        utcCal.timeZone = TimeZone(identifier: "UTC")!
        let comps = utcCal.dateComponents([.hour, .minute, .second], from: date)
        let utcMinutes = Double(comps.hour ?? 0) * 60 + Double(comps.minute ?? 0) + Double(comps.second ?? 0) / 60

        var trueSolarTime = utcMinutes + eqTime + 4 * longitude
        trueSolarTime = trueSolarTime.truncatingRemainder(dividingBy: 1440)
        if trueSolarTime < 0 { trueSolarTime += 1440 }

        var hourAngle = trueSolarTime / 4 - 180
        if hourAngle < -180 { hourAngle += 360 }

        let latRad = toRad(latitude)
        let declRad = toRad(decl)
        let haRad = toRad(hourAngle)

        let cosZenith = sin(latRad) * sin(declRad) + cos(latRad) * cos(declRad) * cos(haRad)
        let zenith = toDeg(acos(min(1, max(-1, cosZenith))))
        let elevation = 90 - zenith

        let azimuthDenom = cos(latRad) * sin(toRad(zenith))
        var azimuth: Double
        if abs(azimuthDenom) < 1e-6 {
            azimuth = latitude > decl ? 180 : 0
        } else {
            var cosAz = (sin(declRad) - sin(latRad) * cos(toRad(zenith))) / azimuthDenom
            cosAz = min(1, max(-1, cosAz))
            azimuth = toDeg(acos(cosAz))
            if hourAngle > 0 {
                azimuth = 360 - azimuth
            }
        }

        return Position(elevation: elevation, azimuth: azimuth, declination: decl)
    }

    /// Estimates solar noon nearest to `date` for the given longitude.
    private static func solarNoonNear(date: Date, longitude: Double) -> Date {
        let jd = julianDay(date)
        let t = julianCentury(jd)
        let eqTime = equationOfTime(t)

        var noonMinutesUTC = 720 - eqTime - 4 * longitude
        noonMinutesUTC = noonMinutesUTC.truncatingRemainder(dividingBy: 1440)
        if noonMinutesUTC < 0 { noonMinutesUTC += 1440 }

        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(identifier: "UTC")!
        let dayComponents = utcCal.dateComponents([.year, .month, .day], from: date)
        let dayStart = utcCal.date(from: dayComponents)!

        let candidates = [-1, 0, 1].map { offset in
            dayStart.addingTimeInterval(Double(offset) * 86400 + noonMinutesUTC * 60)
        }
        return candidates.min { abs($0.timeIntervalSince(date)) < abs($1.timeIntervalSince(date)) }!
    }

    /// Finds when the sun crosses `targetElevation` for the local day
    /// containing `date`, searching a 26-hour window centered on local
    /// solar noon (so it's correct at any longitude/timezone).
    static func crossings(date: Date, latitude: Double, longitude: Double, targetElevation: Double) -> Crossings {
        let noon = solarNoonNear(date: date, longitude: longitude)
        let windowStart = noon.addingTimeInterval(-13 * 3600)

        var samples: [(t: Date, el: Double)] = []
        samples.reserveCapacity(13 * 60 + 1)
        var m = 0
        while m <= 26 * 60 {
            let t = windowStart.addingTimeInterval(Double(m) * 60)
            let pos = position(date: t, latitude: latitude, longitude: longitude)
            samples.append((t, pos.elevation))
            m += 2
        }

        var rise: Date?
        var set: Date?
        for i in 1..<samples.count {
            let prev = samples[i - 1]
            let cur = samples[i]
            if prev.el < targetElevation, cur.el >= targetElevation, rise == nil {
                rise = interpolate(prev, cur, targetElevation)
            }
            if prev.el >= targetElevation, cur.el < targetElevation, rise != nil, set == nil {
                set = interpolate(prev, cur, targetElevation)
            }
        }
        return Crossings(rise: rise, set: set)
    }

    private static func interpolate(_ a: (t: Date, el: Double), _ b: (t: Date, el: Double), _ target: Double) -> Date {
        let frac = (target - a.el) / (b.el - a.el)
        return a.t.addingTimeInterval(frac * b.t.timeIntervalSince(a.t))
    }
}
