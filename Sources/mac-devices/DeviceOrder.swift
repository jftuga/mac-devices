// Decides the order devices are listed in, which is the same for text, JSON and HTML.
// macOS returns most devices in no documented order, so sorting keeps output stable and easy to compare.
import Foundation

/// The order of devices within each category.
enum DeviceOrder {
    /// Groups devices by category in display order, and sorts each group.
    static func sorted(_ devices: [Device]) -> [Device] {
        DeviceCategory.allCases.flatMap { category in
            devices.filter { $0.category == category }.sorted(using: comparators(for: category))
        }
    }

    /// The comparisons for a category, most important first.
    private static func comparators(for category: DeviceCategory) -> [KeyPathComparator<Device>] {
        let byName = KeyPathComparator(\Device.name, comparator: .localizedStandard)
        // Many IDs are hexadecimal, so they are compared as plain text.
        let byIdentifier = KeyPathComparator(\Device.identifier, comparator: String.StandardComparator.lexical)
        // Compares numbers by value, so disk2 comes before disk10.
        let byBSDName = KeyPathComparator(\Device.identifier, comparator: .localizedStandard)
        let activeFirst = KeyPathComparator(\Device.activityRank)
        // Names can repeat, so the identifier settles ties.
        switch category {
        case .camera, .microphone, .audioOutput, .display: return [byName, byIdentifier]
        case .disk: return [byBSDName]
        // Most volume IDs are BSD names, such as /dev/disk3s1.
        case .volume: return [byName, byBSDName]
        // USB IDs have a fixed width, so each hub comes before its devices.
        case .usb: return [byIdentifier, byName]
        case .thunderbolt: return [KeyPathComparator(\Device.chainPosition), byName, byIdentifier]
        case .bluetooth: return [activeFirst, byName, byIdentifier]
        case .network: return [activeFirst, byBSDName]
        }
    }
}

private extension Device {
    /// 0 for a connected Bluetooth device or a network interface with a link, 2 for one without, and 1 when that is not reported.
    var activityRank: Int {
        for key in ["connected", "linkUp"] {
            if case .flag(let isActive) = details[key] { return isActive ? 0 : 2 }
        }
        return 1
    }

    /// How many Thunderbolt devices away from the Mac the device is, starting at 1.
    var chainPosition: Int {
        guard case .integer(let position) = details["chainPosition"] else { return 0 }
        return position
    }
}
