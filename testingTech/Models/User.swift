import Foundation

struct User: Identifiable, Codable, Hashable {
    let id: String
    var displayName: String
    var avatarURL: URL?
    var openStatus: OpenStatus
    var currentVenueId: String?
}
