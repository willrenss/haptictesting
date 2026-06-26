import SwiftUI
import Combine

struct HomeView: View {
    @Environment(RealProximityService.self) private var proximity
    @Environment(RealMatchService.self) private var matchService
    @Environment(RealVenueService.self) private var venueService
    @Environment(AuthService.self) private var authService

    @State private var showMatchSuccess = false
    @State private var matchedName = ""
    @State private var backTap = BackTapDetector()

    private var isScanning: Bool { proximity.openStatus == .open }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                if let venue = venueService.currentVenue {
                    VenueChip(venue: venue)
                        .padding(.top, 4)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                RadarView(matches: proximity.nearbyMatches, isScanning: isScanning)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                // Debug: shows live delta — remove once threshold is tuned
                Text(String(format: "δ %.2f", backTap.debugLastDelta))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(backTap.debugLastDelta > 1.2 ? Color.appPrimary : .secondary)
                    .padding(.top, 8)

                StatusToggleButton(status: proximity.openStatus, action: toggleOpen)
                    .padding(.top, 16)

                Group {
                    if !proximity.nearbyMatches.isEmpty {
                        NearbyListView(matches: proximity.nearbyMatches)
                            .padding(.horizontal)
                            .padding(.top, 16)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else if isScanning {
                        ScanningLabel()
                            .padding(.top, 20)
                            .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.4), value: proximity.nearbyMatches.isEmpty)
                .animation(.easeInOut(duration: 0.4), value: isScanning)

                Spacer()
            }

            // Match success overlay
            if showMatchSuccess {
                MatchSuccessOverlay(peerName: matchedName) {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showMatchSuccess = false
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.92)))
                .zIndex(10)
            }
        }
        .navigationTitle("Nearby")
        .navigationBarTitleDisplayMode(.large)
        .animation(.spring(duration: 0.4), value: showMatchSuccess)
        .background {
            // Fallback: UIKit shake gesture when CoreMotion is blocked (MDM devices)
            ShakeDetector {
                if !backTap.isCoreMotionAvailable {
                    triggerMatchDemo()
                }
            }
            .frame(width: 0, height: 0)
        }
        .onAppear {
            backTap.onDoubleTap = { triggerMatchDemo() }
            backTap.start()
        }
        .onDisappear {
            backTap.stop()
        }
        .onChange(of: proximity.nearbyMatches) { _, matches in
            Task {
                for match in matches where match.isMutuallyOpen {
                    await matchService.handleMutualOpen(match: match)
                    matchedName = match.user.displayName
                    withAnimation(.spring(duration: 0.5)) { showMatchSuccess = true }
                    try? await Task.sleep(for: .seconds(4))
                    withAnimation(.easeInOut(duration: 0.3)) { showMatchSuccess = false }
                }
            }
        }
    }

    private func toggleOpen() {
        if proximity.openStatus == .open {
            proximity.openStatus = .closed
            proximity.stopScanning()
        } else {
            proximity.openStatus = .open
            proximity.startScanning()
        }
    }

    private func triggerMatchDemo() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let demoNames = ["Alex", "Jordan", "Sam", "Riley", "Casey"]
        matchedName = demoNames.randomElement() ?? "Someone"
        withAnimation(.spring(duration: 0.5)) { showMatchSuccess = true }
        Task {
            try? await Task.sleep(for: .seconds(4))
            withAnimation(.easeInOut(duration: 0.3)) { showMatchSuccess = false }
        }
    }
}

// MARK: - Radar

struct RadarView: View {
    let matches: [ProximityMatch]
    let isScanning: Bool

    @State private var sweepAngle: Double = 0
    @State private var pulseScales: [CGFloat] = [0.05, 0.05, 0.05]
    @State private var pulseOpacities: [Double] = [0, 0, 0]
    @State private var centerGlow: CGFloat = 1.0

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: size / 2, y: size / 2)
            let radius = size / 2

            ZStack {
                // Background grid rings
                ForEach([1.0, 0.66, 0.33], id: \.self) { scale in
                    Circle()
                        .stroke(Color.appPrimary.opacity(isScanning ? 0.2 : 0.07), lineWidth: 0.8)
                        .frame(width: size * scale, height: size * scale)
                }

                // Crosshair
                Path { p in
                    p.move(to: CGPoint(x: center.x, y: 4))
                    p.addLine(to: CGPoint(x: center.x, y: size - 4))
                    p.move(to: CGPoint(x: 4, y: center.y))
                    p.addLine(to: CGPoint(x: size - 4, y: center.y))
                }
                .stroke(Color.appPrimary.opacity(isScanning ? 0.1 : 0.04), lineWidth: 0.5)

                // Sweep (scanning only)
                if isScanning {
                    // Trailing glow wedge
                    SweepTrail(angle: sweepAngle, size: size)

                    // Sweep arm line
                    SweepArm(angle: sweepAngle, center: center, radius: radius)

                    // Pulse rings
                    ForEach(0..<3, id: \.self) { i in
                        Circle()
                            .stroke(Color.appPrimary, lineWidth: 1.5)
                            .frame(width: size, height: size)
                            .scaleEffect(pulseScales[i])
                            .opacity(pulseOpacities[i])
                    }
                }

                // People blips
                ForEach(matches) { match in
                    let x = center.x + CGFloat(match.relativeX) * radius
                    let y = center.y - CGFloat(match.relativeY) * radius
                    PersonBlip(match: match)
                        .position(x: x, y: y)
                        .animation(.easeInOut(duration: 1.5), value: match.relativeX)
                        .animation(.easeInOut(duration: 1.5), value: match.relativeY)
                }

                // Center dot (me)
                ZStack {
                    if isScanning {
                        Circle()
                            .fill(Color.appPrimary.opacity(0.3))
                            .frame(width: 26, height: 26)
                            .scaleEffect(centerGlow)
                    }
                    Circle()
                        .fill(Color.appPrimary)
                        .frame(width: 13, height: 13)
                    Circle()
                        .fill(.white.opacity(0.5))
                        .frame(width: 4, height: 4)
                        .offset(x: -2, y: -2)
                }
                .position(center)
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(
                Circle()
                    .stroke(Color.appPrimary.opacity(isScanning ? 0.35 : 0.12), lineWidth: 1)
            )
        }
        .animation(.easeInOut(duration: 0.5), value: isScanning)
        .onChange(of: isScanning) { _, scanning in
            scanning ? startAnimations() : stopAnimations()
        }
        .onAppear {
            if isScanning { startAnimations() }
        }
    }

    private func startAnimations() {
        // Sweep rotation: 0 → 360 in 3s, repeat
        sweepAngle = 0
        withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
            sweepAngle = 360
        }

        // Pulse rings staggered
        for i in 0..<3 {
            pulseScales[i] = 0.05
            pulseOpacities[i] = 0.7
            let delay = Double(i) * 0.9
            withAnimation(.easeOut(duration: 2.5).repeatForever(autoreverses: false).delay(delay)) {
                pulseScales[i] = 1.0
                pulseOpacities[i] = 0
            }
        }

        // Center glow pulse
        withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
            centerGlow = 1.8
        }
    }

    private func stopAnimations() {
        pulseScales = [0.05, 0.05, 0.05]
        pulseOpacities = [0, 0, 0]
        centerGlow = 1.0
    }
}

struct SweepTrail: View {
    let angle: Double
    let size: CGFloat

    var body: some View {
        Canvas { ctx, canvasSize in
            let r = min(canvasSize.width, canvasSize.height) / 2
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
            let trailDegrees = 70.0
            let startRad = (angle - trailDegrees - 90) * .pi / 180
            let endRad = (angle - 90) * .pi / 180

            var path = Path()
            path.move(to: center)
            path.addArc(center: center, radius: r,
                        startAngle: .radians(startRad),
                        endAngle: .radians(endRad),
                        clockwise: false)
            path.closeSubpath()

            ctx.fill(path, with: .color(Color.appPrimary.opacity(0.12)))
        }
        .frame(width: size, height: size)
    }
}

struct SweepArm: View {
    let angle: Double
    let center: CGPoint
    let radius: CGFloat

    var body: some View {
        Canvas { ctx, size in
            let radians = (angle - 90) * .pi / 180
            let endpoint = CGPoint(
                x: center.x + cos(CGFloat(radians)) * radius,
                y: center.y + sin(CGFloat(radians)) * radius
            )
            var path = Path()
            path.move(to: center)
            path.addLine(to: endpoint)
            ctx.stroke(path, with: .color(Color.appPrimary.opacity(0.75)),
                       style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        }
        .frame(width: center.x * 2, height: center.y * 2)
    }
}

struct PersonBlip: View {
    let match: ProximityMatch
    @State private var ripple = false

    var body: some View {
        ZStack {
            if match.isMutuallyOpen {
                Circle()
                    .stroke(Color.appPrimary.opacity(0.5), lineWidth: 1)
                    .frame(width: 18, height: 18)
                    .scaleEffect(ripple ? 2.2 : 1)
                    .opacity(ripple ? 0 : 1)
                    .animation(.easeOut(duration: 1.4).repeatForever(autoreverses: false), value: ripple)
                    .onAppear { ripple = true }
            }
            Circle()
                .fill(match.isMutuallyOpen ? Color.appPrimary : Color.appSecondary.opacity(0.8))
                .frame(width: 10, height: 10)
                .overlay(Circle().stroke(.white.opacity(0.35), lineWidth: 1))
        }
    }
}

// MARK: - Supporting Views

struct VenueChip: View {
    let venue: Venue
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "mappin.circle.fill").foregroundStyle(Color.appPrimary)
            Text(venue.name).font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.regularMaterial, in: Capsule())
    }
}

struct StatusToggleButton: View {
    let status: OpenStatus
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Circle()
                    .fill(status == .open ? .green : Color(white: 0.5))
                    .frame(width: 10, height: 10)
                Text(status.label)
                    .fontWeight(.semibold)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 14)
            .background(.regularMaterial, in: Capsule())
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.25), value: status)
    }
}

struct NearbyListView: View {
    let matches: [ProximityMatch]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("People nearby")
                .font(.headline)
                .padding(.bottom, 8)
            ForEach(matches) { match in
                HStack {
                    Circle()
                        .fill(match.isMutuallyOpen ? Color.appPrimary : Color.appSecondary)
                        .frame(width: 8, height: 8)
                    Text(match.user.displayName).fontWeight(.medium)
                    if match.isMutuallyOpen {
                        Text("mutual")
                            .font(.caption2)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Color.appPrimary.opacity(0.15))
                            .clipShape(Capsule())
                    }
                    Spacer()
                    if let dist = match.distance {
                        Text(String(format: "%.1fm", dist))
                            .foregroundStyle(.secondary).font(.caption)
                    }
                }
                .padding(.vertical, 8)
                Divider()
            }
        }
    }
}

struct ScanningLabel: View {
    @State private var dotCount = 0
    private let timer = Timer.publish(every: 0.45, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "antenna.radiowaves.left.and.right")
                .font(.caption).foregroundStyle(Color.appPrimary)
            Text("Scanning\(String(repeating: ".", count: dotCount))")
                .font(.caption).foregroundStyle(.secondary)
                .frame(minWidth: 90, alignment: .leading)
                .monospacedDigit()
        }
        .onReceive(timer) { _ in dotCount = (dotCount + 1) % 4 }
    }
}

// MARK: - Match Success Overlay

struct MatchSuccessOverlay: View {
    let peerName: String
    let onDismiss: () -> Void

    @State private var ring1Scale: CGFloat = 0.3
    @State private var ring2Scale: CGFloat = 0.3
    @State private var ring3Scale: CGFloat = 0.3
    @State private var ring1Opacity: Double = 0.8
    @State private var ring2Opacity: Double = 0.8
    @State private var ring3Opacity: Double = 0.8
    @State private var iconScale: CGFloat = 0.4
    @State private var contentOpacity: Double = 0

    var body: some View {
        ZStack {
            // Blurred backdrop
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 32) {
                // Animated rings + icon
                ZStack {
                    ForEach([(ring1Scale, ring1Opacity),
                             (ring2Scale, ring2Opacity),
                             (ring3Scale, ring3Opacity)],
                            id: \.0) { scale, opacity in
                        Circle()
                            .stroke(Color.appPrimary.opacity(opacity * 0.4), lineWidth: 1.5)
                            .frame(width: 160, height: 160)
                            .scaleEffect(scale)
                    }

                    Circle()
                        .fill(Color.appPrimary.opacity(0.15))
                        .frame(width: 100, height: 100)

                    Image(systemName: "person.2.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.appPrimary)
                }
                .scaleEffect(iconScale)

                VStack(spacing: 8) {
                    Text("You're both open!")
                        .font(.title2.bold())

                    Text("You and **\(peerName)** are both\nopen to connect right now")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .opacity(contentOpacity)

                Button(action: onDismiss) {
                    Text("Nice!")
                        .fontWeight(.semibold)
                        .frame(width: 140)
                        .padding(.vertical, 14)
                        .background(Color.appPrimary)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .opacity(contentOpacity)
            }
            .padding(40)
        }
        .onAppear {
            // Staggered ring bursts
            withAnimation(.easeOut(duration: 1.8)) { ring1Scale = 1.0; ring1Opacity = 0 }
            withAnimation(.easeOut(duration: 1.8).delay(0.25)) { ring2Scale = 1.0; ring2Opacity = 0 }
            withAnimation(.easeOut(duration: 1.8).delay(0.5)) { ring3Scale = 1.0; ring3Opacity = 0 }

            // Center icon bounces in
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                iconScale = 1.0
            }

            // Text + button fade in
            withAnimation(.easeIn(duration: 0.4).delay(0.3)) {
                contentOpacity = 1
            }
        }
    }
}
