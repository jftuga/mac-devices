// Describes why a collector could not read its devices.
// Main prints the description next to the collector's label.

/// A failure that prevents a collector from returning a complete result.
enum CollectorError: Error, CustomStringConvertible {
    case systemCall(operation: String, status: Int32)
    case unavailable(operation: String)
    case accessDenied(settingsPane: String)

    var description: String {
        switch self {
        case .systemCall(let operation, let status): "\(operation) failed with status \(status)"
        case .unavailable(let operation): "\(operation) returned no result"
        case .accessDenied(let settingsPane): "access denied; allow your terminal in System Settings > Privacy & Security > \(settingsPane)"
        }
    }
}
