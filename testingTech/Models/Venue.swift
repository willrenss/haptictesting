import Foundation

struct Venue: Identifiable, Codable {
    let id: String
    var name: String
    var category: Category
    var address: String
    var latitude: Double
    var longitude: Double
    var currentPrompt: IcebreakerPrompt?
    var checkedInCount: Int

    enum Category: String, Codable, CaseIterable {
        case cafe, coworking, library, other
    }
}

extension Venue {
    static let mockData: [Venue] = [
        Venue(
            id: "v1",
            name: "Kopi Nusantara",
            category: .cafe,
            address: "Jl. Sudirman No. 1, Jakarta",
            latitude: -6.2088,
            longitude: 106.8456,
            currentPrompt: IcebreakerPrompt(
                id: "p1",
                text: "What are you working on today?",
                venueId: "v1",
                expiresAt: .now.addingTimeInterval(3600)
            ),
            checkedInCount: 7
        ),
        Venue(
            id: "v2",
            name: "Space Coworking",
            category: .coworking,
            address: "Jl. Thamrin No. 5, Jakarta",
            latitude: -6.1944,
            longitude: 106.8229,
            currentPrompt: nil,
            checkedInCount: 12
        ),
        Venue(
            id: "v3",
            name: "Perpustakaan Nasional",
            category: .library,
            address: "Jl. Salemba Raya No. 28A",
            latitude: -6.1994,
            longitude: 106.8406,
            currentPrompt: IcebreakerPrompt(
                id: "p2",
                text: "Buku favorit kamu saat ini?",
                venueId: "v3",
                expiresAt: .now.addingTimeInterval(7200)
            ),
            checkedInCount: 4
        )
    ]
}
