import Foundation

struct ProximityMatch: Identifiable, Equatable {
    let id: String
    let user: User
    var distance: Float?
    var relativeX: Double
    var relativeY: Double
    var isMutuallyOpen: Bool
    var timestamp: Date
}

extension ProximityMatch {
    static let mockData: [ProximityMatch] = [
        ProximityMatch(
            id: "m1",
            user: User(id: "u1", displayName: "Alex", openStatus: .open),
            distance: 1.5,
            relativeX: 0.35,
            relativeY: 0.45,
            isMutuallyOpen: true,
            timestamp: .now
        ),
        ProximityMatch(
            id: "m2",
            user: User(id: "u2", displayName: "Sam", openStatus: .open),
            distance: 3.2,
            relativeX: -0.50,
            relativeY: 0.20,
            isMutuallyOpen: false,
            timestamp: .now
        ),
        ProximityMatch(
            id: "m3",
            user: User(id: "u3", displayName: "Jordan", openStatus: .open),
            distance: 4.8,
            relativeX: 0.10,
            relativeY: -0.60,
            isMutuallyOpen: true,
            timestamp: .now
        )
    ]
}
