import Foundation

struct IcebreakerPrompt: Identifiable, Codable {
    let id: String
    var text: String
    var venueId: String
    var expiresAt: Date
}
