import Foundation
import CoreLocation
import Combine

/// Publishes the phone's GPS coordinate and compass heading. The Meta
/// Wearables Device Access Toolkit (DAT) currently exposes camera and
/// audio from the glasses, but not GPS/compass — so on-site location and
/// heading come from the paired iPhone's own sensors (CoreLocation),
/// exactly as they would for any other location-aware iOS app. We then
/// push the computed sun/placement info to the glasses display via
/// `GlassesDisplayManager`.
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {

    @Published var latitude: Double = 37.7749
    @Published var longitude: Double = -122.4194
    @Published var heading: Double = 0 // compass degrees, 0 = true north
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.headingFilter = 1
    }

    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    func start() {
        manager.startUpdatingLocation()
        if CLLocationManager.headingAvailable() {
            manager.startUpdatingHeading()
        }
    }

    func stop() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
            start()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        latitude = loc.coordinate.latitude
        longitude = loc.coordinate.longitude
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        guard newHeading.headingAccuracy >= 0 else { return }
        // trueHeading requires location services; fall back to magneticHeading.
        heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
    }
}
