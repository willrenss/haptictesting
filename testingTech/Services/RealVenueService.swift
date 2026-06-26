import Foundation
import CoreLocation

@Observable
final class RealVenueService: NSObject, VenueServiceProtocol {
    var currentVenue: Venue? = nil
    var nearbyVenues: [Venue] = []
    var locationAuthStatus: CLAuthorizationStatus = .notDetermined
    var userLocation: CLLocation? = nil

    private let locationManager = CLLocationManager()
    private let detectionRadius: CLLocationDistance = 100 // meters

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        nearbyVenues = Venue.seedData
    }

    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }

    func startUpdating() {
        guard locationAuthStatus == .authorizedWhenInUse || locationAuthStatus == .authorizedAlways else {
            requestPermission()
            return
        }
        locationManager.startUpdatingLocation()
    }

    func stopUpdating() {
        locationManager.stopUpdatingLocation()
    }

    func checkIn(to venue: Venue) async throws {
        currentVenue = venue
    }

    func checkOut() async {
        currentVenue = nil
    }

    private func updateNearbyVenues(from location: CLLocation) {
        let sorted = Venue.seedData
            .map { venue -> (Venue, CLLocationDistance) in
                let vLoc = CLLocation(latitude: venue.latitude, longitude: venue.longitude)
                return (venue, location.distance(from: vLoc))
            }
            .sorted { $0.1 < $1.1 }

        nearbyVenues = sorted.map(\.0)

        // Auto check-in to nearest venue within radius if not already checked in
        if currentVenue == nil,
           let (nearest, dist) = sorted.first,
           dist <= detectionRadius {
            currentVenue = nearest
        }

        // Auto check-out if current venue is now out of range
        if let current = currentVenue {
            let vLoc = CLLocation(latitude: current.latitude, longitude: current.longitude)
            if location.distance(from: vLoc) > detectionRadius * 1.5 {
                currentVenue = nil
            }
        }
    }
}

extension RealVenueService: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        userLocation = location
        updateNearbyVenues(from: location)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        locationAuthStatus = manager.authorizationStatus
        if locationAuthStatus == .authorizedWhenInUse || locationAuthStatus == .authorizedAlways {
            locationManager.startUpdatingLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
    }
}

extension Venue {
    static let seedData: [Venue] = [
        Venue(id: "v1", name: "Kopi Nusantara", category: .cafe,
              address: "Jl. Sudirman No. 1, Jakarta",
              latitude: -6.2088, longitude: 106.8456,
              currentPrompt: IcebreakerPrompt(id: "p1", text: "What are you working on today?",
                                              venueId: "v1", expiresAt: .now.addingTimeInterval(3600)),
              checkedInCount: 0),
        Venue(id: "v2", name: "Space Coworking", category: .coworking,
              address: "Jl. Thamrin No. 5, Jakarta",
              latitude: -6.1944, longitude: 106.8229,
              currentPrompt: nil, checkedInCount: 0),
        Venue(id: "v3", name: "Perpustakaan Nasional", category: .library,
              address: "Jl. Salemba Raya No. 28A",
              latitude: -6.1994, longitude: 106.8406,
              currentPrompt: IcebreakerPrompt(id: "p2", text: "Buku favorit kamu saat ini?",
                                              venueId: "v3", expiresAt: .now.addingTimeInterval(7200)),
              checkedInCount: 0)
    ]
}
