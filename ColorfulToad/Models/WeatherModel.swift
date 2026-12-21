import CoreLocation
import Foundation
import Observation
import WidgetKit

/// The app's side of the weather: keeps the cached forecasts, fetches new ones when the app is
/// opened or a weather component changes, and tracks the iPhone's location for components set
/// to "Current location". The widget reads the same cache and refreshes it on its own schedule.
@MainActor
@Observable
final class WeatherModel: NSObject, CLLocationManagerDelegate {
    private(set) var forecasts: [String: WeatherForecast]
    private(set) var authorization: CLAuthorizationStatus
    private let manager = CLLocationManager()
    /// The locations the components use, remembered for refreshes after a location update.
    private var locations: [WeatherLocation] = []
    private var isUpdating = false

    override init() {
        forecasts = WeatherStorage.load()
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    /// Fetches out-of-date forecasts for `locations` (all of them with `force`). Asks for
    /// location access first if one of them is "Current location".
    /// `remembers: false` (editor preview) fetches without changing the list of places
    /// refreshed after a location update.
    func refresh(_ locations: [WeatherLocation], force: Bool = false, asksForLocation: Bool = true, remembers: Bool = true) async {
        if remembers { self.locations = locations }
        if asksForLocation, locations.contains(where: \.isCurrent) { requestLocation() }
        guard !locations.isEmpty, !isUpdating else { return }
        isUpdating = true
        defer { isUpdating = false }
        let updated = await WeatherUpdater.update(locations, in: forecasts, force: force)
        if updated != forecasts {
            forecasts = updated
            try? WeatherStorage.save(updated)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private func requestLocation() {
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
        default: break
        }
    }

    // MARK: CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorization = status
            if status == .authorizedWhenInUse || status == .authorizedAlways { self.manager.requestLocation() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        let coordinate = location.coordinate
        Task { @MainActor in
            WeatherSettings.saveCurrentCoordinates(latitude: coordinate.latitude, longitude: coordinate.longitude)
            await self.refresh(self.locations, asksForLocation: false)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Keep the last known position; the weather stays as it is.
    }
}
