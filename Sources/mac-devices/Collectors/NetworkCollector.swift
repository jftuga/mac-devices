// Lists network interfaces through SystemConfiguration: Wi-Fi, Ethernet, Thunderbolt and bridges.
// macOS leaves VPN tunnels and its own internal interfaces out of this list.
import Foundation
import SystemConfiguration

/// Collects network interfaces.
struct NetworkCollector: DeviceCollector {
    let label = "network interfaces"
    let categories: Set<DeviceCategory> = [.network]

    func collect() throws -> [Device] {
        guard let store = SCDynamicStoreCreate(kCFAllocatorDefault, PGM_NAME as CFString, nil, nil) else { throw CollectorError.unavailable(operation: "SCDynamicStoreCreate") }
        guard let interfaces = SCNetworkInterfaceCopyAll() as? [SCNetworkInterface] else { throw CollectorError.unavailable(operation: "SCNetworkInterfaceCopyAll") }
        let hardware = try IORegistryEntry.services(ofClass: "IONetworkInterface")
        let hardwareByName = Dictionary(hardware.compactMap { entry in entry.property("BSD Name", as: String.self).map { ($0, entry) } }, uniquingKeysWith: { first, _ in first })
        return interfaces.compactMap { makeDevice($0, store: store, hardwareByName: hardwareByName) }
    }

    /// Reports whether an interface type exists only in software, built on top of other interfaces.
    static func isVirtual(type: String) -> Bool {
        // SystemConfiguration has no public constant for bridges.
        [kSCNetworkInterfaceTypeVLAN as String, kSCNetworkInterfaceTypeBond as String, "Bridge"].contains(type)
    }

    /// Builds a device, or returns nil for an interface with no BSD name, which cannot carry traffic.
    private func makeDevice(_ interface: SCNetworkInterface, store: SCDynamicStore, hardwareByName: [String: IORegistryEntry]) -> Device? {
        guard let bsdName = SCNetworkInterfaceGetBSDName(interface) as String? else { return nil }
        let type = SCNetworkInterfaceGetInterfaceType(interface) as String? ?? "Unknown"
        let isWiFi = type == kSCNetworkInterfaceTypeIEEE80211 as String
        let isVirtual = Self.isVirtual(type: type)
        let hardware = hardwareByName[bsdName]
        let isLinkUp = isLinkUp(bsdName, store: store)
        // Only the nearest USB device is the adapter. Those above it are hubs, often from another manufacturer.
        let usbAdapter = hardware?.lineage.first { $0.conforms(to: "IOUSBHostDevice") }
        var details: [String: DetailValue] = ["kind": .text(isWiFi ? "Wi-Fi" : type)]
        if let isLinkUp { details["linkUp"] = .flag(isLinkUp) }
        if let address = SCNetworkInterfaceGetHardwareAddressString(interface) as String? { details["macAddress"] = .text(address) }
        // Without a link, drivers report either zero or the fastest speed they support. The speed of Wi-Fi changes constantly.
        if isLinkUp == true, !isWiFi, let bitsPerSecond = linkSpeed(bsdName, hardware: hardware) { details["linkMbps"] = .number(Double(bitsPerSecond) / 1_000_000) }
        return Device(
            category: .network,
            name: (SCNetworkInterfaceGetLocalizedDisplayName(interface) as String?)?.nonBlank ?? bsdName,
            manufacturer: usbAdapter?.property("USB Vendor Name", as: String.self)?.manufacturerName,
            identifier: bsdName,
            transport: isVirtual ? "Virtual" : hardware.flatMap(transportName),
            isVirtual: isVirtual,
            details: details
        )
    }

    private func isLinkUp(_ bsdName: String, store: SCDynamicStore) -> Bool? {
        let link = SCDynamicStoreCopyValue(store, "State:/Network/Interface/\(bsdName)/Link" as CFString) as? [String: Any]
        return link?["Active"] as? Bool
    }

    /// Reads the link speed in bits per second from the driver, or from the kernel for newer drivers that report zero.
    private func linkSpeed(_ bsdName: String, hardware: IORegistryEntry?) -> Int? {
        if let speed: Int = hardware?.inheritedProperty("IOLinkSpeed"), speed > 0 { return speed }
        var query = [CTL_NET, PF_LINK, NETLINK_GENERIC, IFMIB_IFDATA, Int32(if_nametoindex(bsdName)), IFDATA_GENERAL]
        var data = ifmibdata()
        var size = MemoryLayout<ifmibdata>.size
        guard sysctl(&query, UInt32(query.count), &data, &size, nil, 0) == 0, data.ifmd_data.ifi_baudrate > 0 else { return nil }
        return Int(clamping: data.ifmd_data.ifi_baudrate)
    }

    /// Names the bus an interface is attached to, or returns nil when it is not recognized.
    private func transportName(of hardware: IORegistryEntry) -> String? {
        // The second USB class covers ports where the Mac acts as the USB device instead of the host.
        if hardware.lineage.contains(where: { $0.conforms(to: "IOUSBHostDevice") || $0.conforms(to: "IOUSBDeviceInterface") }) { return "USB" }
        if hardware.lineage.contains(where: { $0.conforms(to: "IOThunderboltController") }) { return "Thunderbolt" }
        return hardware.inheritedProperty("IOBuiltin") == true ? "Built-in" : nil
    }
}
