// Describes why a collector could not read its devices.
// Main prints the description next to the collector's label.

/// A failure that prevents a collector from returning a complete result.
enum CollectorError: Error, CustomStringConvertible {
    case systemCall(operation: String, status: Int32)
    case unavailable(operation: String)
    case accessDenied(settingsPane: String)
    /// macOS has neither allowed nor denied access. It does not ask when the program runs over SSH.
    case accessNotGranted(settingsPane: String)

    var description: String {
        switch self {
        case .systemCall(let operation, let status): "\(operation) failed with status \(status)"
        case .unavailable(let operation): "\(operation) returned no result"
        case .accessDenied(let settingsPane): "access denied; allow your terminal in System Settings > Privacy & Security > \(settingsPane)"
        case .accessNotGranted(let settingsPane): "access not granted; run this in a terminal on the Mac itself, not over SSH, and allow that terminal in System Settings > Privacy & Security > \(settingsPane)"
        }
    }
}
