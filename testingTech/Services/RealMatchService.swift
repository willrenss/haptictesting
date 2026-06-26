import Foundation
import SwiftData
import CoreHaptics

@Observable
final class RealMatchService: MatchServiceProtocol {
    var recentMatches: [ProximityMatch] = []

    private var modelContext: ModelContext?
    private var hapticEngine: CHHapticEngine?
    private var notifiedMatchIds: Set<String> = []

    init() {
        prepareHaptics()
    }

    func configure(with context: ModelContext) {
        modelContext = context
        loadHistory(from: context)
    }

    func handleMutualOpen(match: ProximityMatch) async {
        guard !notifiedMatchIds.contains(match.id) else { return }
        notifiedMatchIds.insert(match.id)

        if !recentMatches.contains(where: { $0.id == match.id }) {
            recentMatches.insert(match, at: 0)
        }

        saveRecord(match)
        playMatchHaptic()
    }

    private func saveRecord(_ match: ProximityMatch) {
        guard let context = modelContext else { return }
        let record = MatchRecord(
            id: match.id + "_\(Date().timeIntervalSince1970)",
            peerName: match.user.displayName,
            distance: Double(match.distance ?? 0),
            timestamp: match.timestamp
        )
        context.insert(record)
        try? context.save()
    }

    private func loadHistory(from context: ModelContext) {
        let descriptor = FetchDescriptor<MatchRecord>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        let records = (try? context.fetch(descriptor)) ?? []
        // Convert MatchRecord → ProximityMatch for display
        recentMatches = records.map { record in
            ProximityMatch(
                id: record.id,
                user: User(id: record.id, displayName: record.peerName, openStatus: .open),
                distance: Float(record.distance),
                relativeX: 0,
                relativeY: 0,
                isMutuallyOpen: true,
                timestamp: record.timestamp
            )
        }
    }

    private func prepareHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        hapticEngine = try? CHHapticEngine()
        try? hapticEngine?.start()
    }

    private func playMatchHaptic() {
        guard let engine = hapticEngine,
              CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        let events = [
            CHHapticEvent(eventType: .hapticTransient,
                          parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                          ], relativeTime: 0),
            CHHapticEvent(eventType: .hapticTransient,
                          parameters: [
                            CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                          ], relativeTime: 0.15)
        ]
        if let pattern = try? CHHapticPattern(events: events, parameters: []),
           let player = try? engine.makePlayer(with: pattern) {
            try? player.start(atTime: 0)
        }
    }
}
