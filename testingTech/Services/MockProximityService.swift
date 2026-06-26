import Foundation

@Observable
final class MockProximityService: ProximityServiceProtocol {
    var nearbyMatches: [ProximityMatch] = []

    private var timer: Timer?

    func startScanning() {
        nearbyMatches = ProximityMatch.mockData
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.simulateMovement()
        }
    }

    func stopScanning() {
        timer?.invalidate()
        timer = nil
        nearbyMatches = []
    }

    private func simulateMovement() {
        nearbyMatches = nearbyMatches.map { match in
            var m = match
            m.relativeX = (m.relativeX + Double.random(in: -0.08...0.08)).clamped(to: -1...1)
            m.relativeY = (m.relativeY + Double.random(in: -0.08...0.08)).clamped(to: -1...1)
            m.distance = Float.random(in: 0.5...5.0)
            return m
        }
    }
}

private extension Double {
    func clamped(to range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
