import Foundation

protocol VenueServiceProtocol: AnyObject {
    var currentVenue: Venue? { get }
    var nearbyVenues: [Venue] { get }
    func checkIn(to venue: Venue) async throws
    func checkOut() async
}

@Observable
final class MockVenueService: VenueServiceProtocol {
    var currentVenue: Venue? = nil
    var nearbyVenues: [Venue] = Venue.mockData

    func checkIn(to venue: Venue) async throws {
        try await Task.sleep(for: .milliseconds(600))
        currentVenue = venue
    }

    func checkOut() async {
        currentVenue = nil
    }
}
