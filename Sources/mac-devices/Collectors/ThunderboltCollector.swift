// Lists attached Thunderbolt and USB4 devices by reading the IOKit registry.
// The Mac's own Thunderbolt controllers sit at depth 0 and are left out.

/// Collects connected Thunderbolt devices.
struct ThunderboltCollector: DeviceCollector {
    let label = "Thunderbolt"
    let categories: Set<DeviceCategory> = [.thunderbolt]

    func collect() throws -> [Device] {
        try IORegistryEntry.services(ofClass: "IOThunderboltSwitch").compactMap(makeDevice)
    }

    private func makeDevice(from entry: IORegistryEntry) -> Device? {
        guard let depth: Int = entry.property("Depth"), depth > 0 else { return nil }
        let uid: Int64 = entry.property("UID") ?? 0
        return Device(
            category: .thunderbolt,
            name: entry.property("Device Model Name", as: String.self)?.nonBlank ?? "Thunderbolt device",
            manufacturer: entry.property("Device Vendor Name", as: String.self)?.manufacturerName,
            identifier: String(UInt64(bitPattern: uid), radix: 16),
            transport: "Thunderbolt",
            isVirtual: false,
            details: ["chainPosition": .integer(depth)]
        )
    }
}
