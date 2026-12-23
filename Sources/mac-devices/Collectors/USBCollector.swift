// Lists every device on the USB buses, including hubs, by reading the IOKit registry.
// A USB camera, microphone or disk also appears in its own category.

/// Collects connected USB devices.
struct USBCollector: DeviceCollector {
    let label = "USB"
    let categories: Set<DeviceCategory> = [.usb]

    private let deviceClassName = "IOUSBHostDevice"
    private let hubDeviceClass = 9

    func collect() throws -> [Device] {
        try IORegistryEntry.services(ofClass: deviceClassName).map(makeDevice)
    }

    private func makeDevice(from entry: IORegistryEntry) -> Device {
        let vendorID: Int = entry.property("idVendor") ?? 0
        let productID: Int = entry.property("idProduct") ?? 0
        let vendorAndProduct = hexadecimal(vendorID, width: 4) + ":" + hexadecimal(productID, width: 4)
        var details: [String: DetailValue] = ["vendorProductID": .text(vendorAndProduct), "hub": .flag(entry.property("bDeviceClass") == hubDeviceClass)]
        // A device plugged directly into the Mac has no parent.
        if let hub = entry.lineage.dropFirst().first(where: { $0.conforms(to: deviceClassName) }) { details["parent"] = .text(identifier(of: hub)) }
        if let serial = entry.property("USB Serial Number", as: String.self)?.nonBlank { details["serial"] = .text(serial) }
        if let bitsPerSecond: Int = entry.property("UsbLinkSpeed") { details["linkMbps"] = .number(Double(bitsPerSecond) / 1_000_000) }
        return Device(
            category: .usb,
            name: name(of: entry) ?? "USB device \(vendorAndProduct)",
            manufacturer: entry.property("USB Vendor Name", as: String.self)?.manufacturerName,
            identifier: identifier(of: entry),
            transport: "USB",
            isVirtual: false,
            details: details
        )
    }

    /// The product name. macOS replaces characters such as slashes in "USB Product Name", so the original is preferred.
    private func name(of entry: IORegistryEntry) -> String? {
        entry.property("kUSBProductString", as: String.self)?.nonBlank ?? entry.property("USB Product Name", as: String.self)?.nonBlank
    }

    /// The device's location on the USB buses, which depends on the ports it is connected through.
    private func identifier(of entry: IORegistryEntry) -> String {
        let location: Int = entry.property("locationID") ?? 0
        return "0x" + hexadecimal(Int(UInt32(truncatingIfNeeded: location)), width: 8)
    }

    private func hexadecimal(_ value: Int, width: Int) -> String {
        let digits = String(value, radix: 16)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }
}
