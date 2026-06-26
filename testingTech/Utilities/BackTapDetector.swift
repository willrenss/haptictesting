import CoreMotion
import SwiftUI

// Detects physical back-tap (or shake) to trigger demo animation.
// Primary: delta-based accelerometer detection (100 Hz CoreMotion).
// Fallback: UIKit shake gesture via ShakeViewRepresentable when CoreMotion is
// unavailable (e.g., MDM-managed devices that block com.apple.CoreMotion).
@Observable
final class BackTapDetector {
    var onDoubleTap: (() -> Void)?
    var debugLastDelta: Double = 0
    var isCoreMotionAvailable: Bool = false

    private let motion = CMMotionManager()
    private var prev: CMAcceleration?
    private var lastPeakTime: Date?
    private var peakCooldown = false

    private let deltaThreshold: Double = 1.0
    private let cooldown: TimeInterval = 0.12
    private let window: TimeInterval = 0.55

    func start() {
        guard motion.isAccelerometerAvailable else {
            isCoreMotionAvailable = false
            return
        }
        isCoreMotionAvailable = true
        motion.accelerometerUpdateInterval = 0.01
        motion.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let self, let data else { return }
            defer { self.prev = data.acceleration }
            guard let prev = self.prev else { return }

            let dx = data.acceleration.x - prev.x
            let dy = data.acceleration.y - prev.y
            let dz = data.acceleration.z - prev.z
            let delta = (dx*dx + dy*dy + dz*dz).squareRoot()

            self.debugLastDelta = delta
            guard !self.peakCooldown, delta > self.deltaThreshold else { return }
            self.handlePeak()
        }
    }

    func stop() {
        motion.stopAccelerometerUpdates()
        prev = nil
        lastPeakTime = nil
        peakCooldown = false
    }

    // Called by ShakeViewRepresentable when CoreMotion is unavailable
    func handleShake() {
        onDoubleTap?()
    }

    private func handlePeak() {
        peakCooldown = true
        Timer.scheduledTimer(withTimeInterval: cooldown, repeats: false) { [weak self] _ in
            self?.peakCooldown = false
        }
        let now = Date()
        if let last = lastPeakTime, now.timeIntervalSince(last) <= window {
            lastPeakTime = nil
            onDoubleTap?()
        } else {
            lastPeakTime = now
        }
    }
}

// MARK: - Shake fallback (UIKit motionBegan, no CoreMotion needed)

struct ShakeDetector: UIViewRepresentable {
    let onShake: () -> Void

    func makeUIView(context: Context) -> ShakeView {
        let view = ShakeView()
        view.onShake = onShake
        return view
    }
    func updateUIView(_ uiView: ShakeView, context: Context) {
        uiView.onShake = onShake
    }

    class ShakeView: UIView {
        var onShake: (() -> Void)?
        override var canBecomeFirstResponder: Bool { true }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            becomeFirstResponder()
        }
        override func motionBegan(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
            if motion == .motionShake { onShake?() }
        }
    }
}
