import SwiftData

enum AppDatabase {
    static let container: ModelContainer = {
        let schema = Schema([MatchRecord.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        return try! ModelContainer(for: schema, configurations: [config])
    }()
}
