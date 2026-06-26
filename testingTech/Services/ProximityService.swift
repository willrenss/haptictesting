import Foundation

protocol ProximityServiceProtocol: AnyObject {
    var nearbyMatches: [ProximityMatch] { get }
    func startScanning()
    func stopScanning()
}
