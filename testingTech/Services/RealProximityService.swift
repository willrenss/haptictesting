import Foundation

#if canImport(NearbyInteraction) && os(iOS)
import NearbyInteraction
import MultipeerConnectivity

// P2P architecture: MC handles peer discovery + NI token exchange + status exchange.
// Both NI token and openStatus are bundled in the same initial payload, so
// isMutuallyOpen is determined purely device-to-device with no server.
@Observable
final class RealProximityService: NSObject, ProximityServiceProtocol {
    var nearbyMatches: [ProximityMatch] = []
    var openStatus: OpenStatus = .closed

    private var niSessions: [MCPeerID: NISession] = [:]
    private var peerTokens: [MCPeerID: NIDiscoveryToken] = [:]
    private var peerStatuses: [MCPeerID: OpenStatus] = [:]
    private var mcSession: MCSession?
    private var mcBrowser: MCNearbyServiceBrowser?
    private var mcAdvertiser: MCNearbyServiceAdvertiser?

    private let localPeer = MCPeerID(displayName: UIDevice.current.name)
    private let serviceType = "nearby-connect"

    func startScanning() {
        guard NISession.deviceCapabilities.supportsPreciseDistanceMeasurement else { return }
        setupMultipeer()
    }

    func stopScanning() {
        niSessions.values.forEach { $0.invalidate() }
        niSessions.removeAll()
        peerTokens.removeAll()
        peerStatuses.removeAll()
        mcBrowser?.stopBrowsingForPeers()
        mcAdvertiser?.stopAdvertisingPeer()
        mcSession?.disconnect()
        mcSession = nil
        nearbyMatches = []
    }

    private func setupMultipeer() {
        mcSession = MCSession(peer: localPeer, securityIdentity: nil, encryptionPreference: .required)
        mcSession?.delegate = self
        mcBrowser = MCNearbyServiceBrowser(peer: localPeer, serviceType: serviceType)
        mcBrowser?.delegate = self
        mcBrowser?.startBrowsingForPeers()
        mcAdvertiser = MCNearbyServiceAdvertiser(peer: localPeer, discoveryInfo: nil, serviceType: serviceType)
        mcAdvertiser?.delegate = self
        mcAdvertiser?.startAdvertisingPeer()
    }

    private func startNISession(with peer: MCPeerID) {
        guard NISession.deviceCapabilities.supportsPreciseDistanceMeasurement else { return }
        let session = NISession()
        session.delegate = self
        niSessions[peer] = session
        sendPayload(to: peer, niToken: session.discoveryToken)
    }

    // Bundles NI token + local openStatus into one payload.
    // NIDiscoveryToken is binary — must base64-encode before JSON to avoid
    // NSInvalidArgumentException crash (Data is not a valid JSON type).
    private func sendPayload(to peer: MCPeerID, niToken: NIDiscoveryToken?) {
        guard let session = mcSession else { return }
        var payload: [String: String] = ["status": openStatus.rawValue]
        if let token = niToken,
           let tokenData = try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true) {
            payload["niToken"] = tokenData.base64EncodedString()
        }
        if let data = try? JSONSerialization.data(withJSONObject: payload) {
            try? session.send(data, toPeers: [peer], with: .reliable)
        }
    }

    private func upsertMatch(peerId: MCPeerID, distance: Float?, direction: simd_float3?) {
        let peerStatus = peerStatuses[peerId] ?? .closed
        let isMutual = openStatus == .open && peerStatus == .open
        let (x, y) = project2D(distance: distance, direction: direction)

        if let idx = nearbyMatches.firstIndex(where: { $0.id == peerId.displayName }) {
            nearbyMatches[idx].distance = distance
            nearbyMatches[idx].relativeX = x
            nearbyMatches[idx].relativeY = y
            nearbyMatches[idx].isMutuallyOpen = isMutual
        } else {
            let user = User(id: peerId.displayName, displayName: peerId.displayName, openStatus: peerStatus)
            nearbyMatches.append(ProximityMatch(
                id: peerId.displayName, user: user,
                distance: distance, relativeX: x, relativeY: y,
                isMutuallyOpen: isMutual, timestamp: .now
            ))
        }
    }

    private func project2D(distance: Float?, direction: simd_float3?) -> (Double, Double) {
        guard let dir = direction, let dist = distance, dist > 0 else {
            return (0, 0)
        }
        let scale = Double(min(dist / 5.0, 1.0))
        return (Double(dir.x) * scale, Double(-dir.z) * scale)
    }
}

// MARK: - NISessionDelegate
extension RealProximityService: NISessionDelegate {
    nonisolated func session(_ session: NISession, didUpdate nearbyObjects: [NINearbyObject]) {
        let objects = nearbyObjects
        Task { @MainActor in
            guard let peer = self.niSessions.first(where: { $0.value === session })?.key else { return }
            for obj in objects {
                self.upsertMatch(peerId: peer, distance: obj.distance, direction: obj.direction)
            }
        }
    }

    nonisolated func session(_ session: NISession, didRemove nearbyObjects: [NINearbyObject], reason: NINearbyObject.RemovalReason) {
        Task { @MainActor in
            guard let peer = self.niSessions.first(where: { $0.value === session })?.key else { return }
            self.nearbyMatches.removeAll { $0.id == peer.displayName }
        }
    }

    nonisolated func session(_ session: NISession, didInvalidateWith error: Error) {
        Task { @MainActor in
            guard let peer = self.niSessions.first(where: { $0.value === session })?.key else { return }
            self.niSessions.removeValue(forKey: peer)
            self.nearbyMatches.removeAll { $0.id == peer.displayName }
        }
    }

    nonisolated func sessionSuspensionEnded(_ session: NISession) {
        Task { @MainActor in
            guard let peer = self.niSessions.first(where: { $0.value === session })?.key,
                  let token = self.peerTokens[peer] else { return }
            session.run(NINearbyPeerConfiguration(peerToken: token))
        }
    }
}

// MARK: - MCSessionDelegate
extension RealProximityService: MCSessionDelegate {
    nonisolated func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        Task { @MainActor in
            switch state {
            case .connected:
                self.startNISession(with: peerID)
            case .notConnected:
                self.niSessions[peerID]?.invalidate()
                self.niSessions.removeValue(forKey: peerID)
                self.peerStatuses.removeValue(forKey: peerID)
                self.nearbyMatches.removeAll { $0.id == peerID.displayName }
            default: break
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        guard let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        Task { @MainActor in
            // Parse peer's openStatus
            if let rawStatus = payload["status"] as? String,
               let status = OpenStatus(rawValue: rawStatus) {
                self.peerStatuses[peerID] = status
            }
            // Parse and run NI session if token present (arrives as base64 string)
            if let tokenBase64 = payload["niToken"] as? String,
               let tokenData = Data(base64Encoded: tokenBase64),
               let token = try? NSKeyedUnarchiver.unarchivedObject(ofClass: NIDiscoveryToken.self, from: tokenData) {
                self.peerTokens[peerID] = token
                if let niSession = self.niSessions[peerID] {
                    niSession.run(NINearbyPeerConfiguration(peerToken: token))
                }
            }
            // Update mutual status on existing matches
            if let idx = self.nearbyMatches.firstIndex(where: { $0.id == peerID.displayName }) {
                let peerStatus = self.peerStatuses[peerID] ?? .closed
                self.nearbyMatches[idx].isMutuallyOpen = self.openStatus == .open && peerStatus == .open
            }
        }
    }

    nonisolated func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    nonisolated func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    nonisolated func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

// MARK: - MCNearbyServiceBrowserDelegate
extension RealProximityService: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) {
        Task { @MainActor in
            guard let session = self.mcSession else { return }
            browser.invitePeer(peerID, to: session, withContext: nil, timeout: 10)
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        Task { @MainActor in
            self.niSessions[peerID]?.invalidate()
            self.niSessions.removeValue(forKey: peerID)
            self.nearbyMatches.removeAll { $0.id == peerID.displayName }
        }
    }

    nonisolated func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {}
}

// MARK: - MCNearbyServiceAdvertiserDelegate
extension RealProximityService: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        Task { @MainActor in invitationHandler(true, self.mcSession) }
    }

    nonisolated func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {}
}

#else

@Observable
final class RealProximityService: ProximityServiceProtocol {
    var nearbyMatches: [ProximityMatch] = []
    var openStatus: OpenStatus = .closed
    func startScanning() {}
    func stopScanning() {}
}

#endif
