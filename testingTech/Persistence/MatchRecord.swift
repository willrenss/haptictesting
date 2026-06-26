import SwiftData
import Foundation

@Model
final class MatchRecord {
    var id: String
    var peerName: String
    var distance: Double
    var timestamp: Date
    var venueId: String?
    var venueName: String?

    init(id: String, peerName: String, distance: Double, timestamp: Date, venueId: String? = nil, venueName: String? = nil) {
        self.id = id
        self.peerName = peerName
        self.distance = distance
        self.timestamp = timestamp
        self.venueId = venueId
        self.venueName = venueName
    }
}
