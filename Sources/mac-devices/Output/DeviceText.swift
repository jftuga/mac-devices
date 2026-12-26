// Turns device details into the words shown to people: labels, values with units, and statuses.
// Shared by the table and the HTML page so both use the same wording. JSON keeps the original keys and values.

/// A short fact shown about a device, such as "Connected".
struct DeviceStatus {
    /// What the status means. The raw value is its class in the HTML page.
    enum Kind: String {
        case virtual
        case on
        case off
    }

    let kind: Kind
    let label: String
}

/// Readable wording for devices.
enum DeviceText {
    /// Readable labels for detail keys, in the order the table shows them.
    private static let labels: [(key: String, label: String)] = [
        ("kind", "Kind"), ("model", "Model"), ("channels", "Channels"), ("sampleRateHz", "Sample rate"),
        ("resolution", "Resolution"), ("renderedPixels", "Rendered pixels"), ("refreshHz", "Refresh rate"), ("mirrors", "Mirrors"),
        ("size", "Size"), ("available", "Available"), ("fileSystem", "File system"), ("mountPoint", "Mount point"), ("disk", "Disk"),
        ("internal", "Internal"), ("removable", "Removable"), ("readOnly", "Read only"),
        ("linkMbps", "Link speed"), ("hub", "Hub"), ("parent", "Parent"), ("chainPosition", "Chain position"), ("macAddress", "MAC address"),
        ("vendorProductID", "Vendor:product"), ("vendorID", "Vendor ID"), ("productID", "Product ID"), ("serial", "Serial")
    ]

    /// Flags shown as a status instead of as a detail. A nil "off" text means false is not worth showing.
    private static let flags: [(key: String, on: String, off: String?)] = [
        ("connected", "Connected", "Not connected"), ("linkUp", "Link up", "Link down"), ("default", "Default", nil), ("main", "Main display", nil)
    ]

    /// The label for a detail key. A key that is not listed is returned as is.
    static func label(for key: String) -> String {
        labels.first { $0.key == key }?.label ?? key
    }

    /// The details of a device that are not shown as a status.
    static func details(of device: Device) -> [String: DetailValue] {
        device.details.filter { detail in !flags.contains { $0.key == detail.key } }
    }

    /// Sorts detail keys into the order the table shows them. Keys without a label come last.
    static func ordered(_ keys: Set<String>) -> [String] {
        let known = labels.map(\.key)
        return known.filter(keys.contains) + keys.subtracting(known).sorted()
    }

    static func statuses(of device: Device) -> [DeviceStatus] {
        let virtual = device.isVirtual ? [DeviceStatus(kind: .virtual, label: "Virtual")] : []
        return virtual + flags.compactMap { flag in
            guard case .flag(let isOn) = device.details[flag.key], let label = isOn ? flag.on : flag.off else { return nil }
            return DeviceStatus(kind: isOn ? .on : .off, label: label)
        }
    }

    /// Why a device is not in use, such as "Link down", or nil when it is in use or does not report it.
    static func inactiveLabel(of device: Device) -> String? {
        statuses(of: device).first { $0.kind == .off }?.label
    }

    /// The value with its unit, which the label does not carry.
    static func value(_ value: DetailValue, key: String) -> String {
        switch (key, value) {
        case ("sampleRateHz", .number(let rate)): "\(DetailValue.number(rate / 1000)) kHz"
        case ("refreshHz", _): "\(value) Hz"
        case ("linkMbps", _): "\(value) Mbps"
        default: value.description
        }
    }
}
