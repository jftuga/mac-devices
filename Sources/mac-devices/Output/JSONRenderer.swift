// Formats the Mac's details and its devices as a JSON object for scripts and tools such as jq.
// Sizes and rates are encoded as plain numbers.
import Foundation

/// Renders devices as JSON.
struct JSONRenderer {
    /// The categories that were requested. When there are none, the list of devices is left out.
    let categories: Set<DeviceCategory>
    /// The Mac itself, or nil to leave it out.
    let system: SystemInfo?

    /// The top level of the output. Nil parts are left out.
    private struct Report: Encodable {
        let system: SystemInfo?
        let devices: [Device]?
    }

    func render(_ devices: [Device]) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let report = Report(system: system, devices: categories.isEmpty ? nil : devices)
        return String(decoding: try encoder.encode(report), as: UTF8.self)
    }
}
