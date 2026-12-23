// Formats devices as a single JSON array for scripts and tools such as jq.
// Sizes and rates are encoded as plain numbers.
import Foundation

/// Renders devices as JSON.
struct JSONRenderer {
    func render(_ devices: [Device]) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(devices), as: UTF8.self)
    }
}
