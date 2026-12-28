// Defines the data model shared by every collector and renderer.
// Detail values keep their native type so JSON stays numeric while the table stays readable.
import Foundation

/// The kinds of device the tool reports, in display order.
/// The raw value is the name used by --only, --exclude and the JSON output.
enum DeviceCategory: String, CaseIterable, Encodable {
    case camera = "cameras"
    case microphone = "microphones"
    case audioOutput = "audio-outputs"
    case display = "displays"
    case disk = "disks"
    case volume = "volumes"
    case usb
    case thunderbolt
    case bluetooth
    case network

    /// Heading shown above the category in table output.
    var title: String {
        switch self {
        case .camera: "Cameras"
        case .microphone: "Microphones"
        case .audioOutput: "Audio outputs"
        case .display: "Displays"
        case .disk: "Disks"
        case .volume: "Mounted volumes"
        case .usb: "USB"
        case .thunderbolt: "Thunderbolt"
        case .bluetooth: "Bluetooth (paired)"
        case .network: "Network interfaces"
        }
    }

    /// The title without qualifiers, for places with little room.
    var shortTitle: String {
        switch self {
        case .volume: "Volumes"
        case .bluetooth: "Bluetooth"
        case .network: "Network"
        case .camera, .microphone, .audioOutput, .display, .disk, .usb, .thunderbolt: title
        }
    }

    /// False for categories whose devices are always reported as physical.
    var canBeVirtual: Bool {
        switch self {
        case .camera, .microphone, .audioOutput, .display, .disk, .volume, .network: true
        case .usb, .thunderbolt, .bluetooth: false
        }
    }
}

/// A category-specific value attached to a device.
enum DetailValue: Encodable, CustomStringConvertible {
    case text(String)
    case integer(Int)
    case number(Double)
    case bytes(Int)
    case flag(Bool)

    var description: String {
        switch self {
        case .text(let value): value
        case .integer(let value): String(value)
        case .number(let value): value.formatted(.number.grouping(.never))
        case .bytes(let value): byteCount(value)
        case .flag(let value): value ? "yes" : "no"
        }
    }

    /// Formats a size the way Finder does, but writes zero as a digit instead of a word.
    private func byteCount(_ value: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowsNonnumericFormatting = false
        return formatter.string(fromByteCount: Int64(value))
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .text(let value): try container.encode(value)
        case .integer(let value), .bytes(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .flag(let value): try container.encode(value)
        }
    }
}

/// One physical or virtual device.
struct Device: Encodable {
    let category: DeviceCategory
    let name: String
    let manufacturer: String?
    /// Identifier within the category, such as a UID, BSD name or Bluetooth address.
    /// BSD names can change after a restart or reconnection.
    let identifier: String
    /// How the device is attached, such as "USB", "Built-in" or "Virtual".
    let transport: String?
    let isVirtual: Bool
    let details: [String: DetailValue]
}
