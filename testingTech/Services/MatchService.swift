import Foundation
import CoreHaptics

protocol MatchServiceProtocol: AnyObject {
    var recentMatches: [ProximityMatch] { get }
    func handleMutualOpen(match: ProximityMatch) async
}

@Observable
final class MockMatchService: MatchServiceProtocol {
    var recentMatches: [ProximityMatch] = []

    private var hapticEngine: CHHapticEngine?

    init() {
        prepareHaptics()
    }

    func handleMutualOpen(match: ProximityMatch) async {
        guard !recentMatches.contains(where: { $0.id == match.id }) else { return }
        recentMatches.insert(match, at: 0)
        playMatchHaptic()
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
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                ],
                relativeTime: 0
            ),
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
                ],
                relativeTime: 0.15
            )
        ]
        if let pattern = try? CHHapticPattern(events: events, parameters: []),
           let player = try? engine.makePlayer(with: pattern) {
            try? player.start(atTime: 0)
        }
    }
}
