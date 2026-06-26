import Foundation

enum OpenStatus: String, Codable, CaseIterable {
    case open, closed, invisible

    var label: String {
        switch self {
        case .open: "Open to connect"
        case .closed: "Busy"
        case .invisible: "Invisible"
        }
    }

    var color: String {
        switch self {
        case .open: "green"
        case .closed: "gray"
        case .invisible: "purple"
        }
    }
}
