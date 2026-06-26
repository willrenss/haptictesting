import SwiftUI

enum AppTab: String, CaseIterable {
    case home, venues, activity, profile

    var title: String {
        switch self {
        case .home: "Nearby"
        case .venues: "Venues"
        case .activity: "Activity"
        case .profile: "Profile"
        }
    }

    var icon: String {
        switch self {
        case .home: "antenna.radiowaves.left.and.right"
        case .venues: "mappin.and.ellipse"
        case .activity: "clock.arrow.trianglehead.counterclockwise.rotate.90"
        case .profile: "person.circle"
        }
    }
}
