// Lists displays through CoreGraphics and AppKit, including mirrored and virtual displays.
// A display with no matching hardware connection in the IOKit registry is reported as virtual.
import AppKit
import ColorSync
import CoreGraphics

/// Hardware details read from an external display that is physically connected.
struct ConnectedPanel {
    let vendor: Int
    let product: Int
    let productName: String?
    /// The video signal the display receives, such as "HDMI", or nil when the driver does not report it.
    var connection: String?
    /// The numeric serial number that CoreGraphics also reports. Used only to tell identical models apart.
    var numericSerial: Int?
    /// The serial number printed on the display, or nil when the driver does not report it.
    var serial: String?

    /// Compares IDs with those CoreGraphics reports for a display.
    /// EDID product codes are 16 bits. Panels that report a wider ID can only be matched by vendor.
    func matches(vendor displayVendor: Int, product displayProduct: Int) -> Bool {
        vendor == displayVendor && (product == displayProduct || product > Int(UInt16.max))
    }

    /// Finds the panel for a display, using the numeric serial number when several are the same model.
    /// If they still cannot be told apart, the result leaves out what could belong to another panel.
    static func find(in panels: [ConnectedPanel], vendor: Int, product: Int, numericSerial: Int) -> ConnectedPanel? {
        let candidates = panels.filter { $0.matches(vendor: vendor, product: product) }
        guard candidates.count > 1 else { return candidates.first }
        let exact = candidates.filter { $0.numericSerial == numericSerial }
        if exact.count == 1 { return exact.first }
        return ConnectedPanel(vendor: vendor, product: product, productName: candidates.first?.productName)
    }
}

/// Collects physical and virtual displays.
struct DisplayCollector: DeviceCollector {
    let label = "displays"
    let categories: Set<DeviceCategory> = [.display]

    func collect() throws -> [Device] {
        let names = screenNames()
        let panels = try externalPanels()
        return try onlineDisplayIDs().map { makeDevice($0, screenName: names[$0], panels: panels) }
    }

    /// Decodes the three-letter maker code, such as "DEL" for Dell, from an EDID vendor number.
    /// Each letter takes five bits, with A stored as 1. Returns nil for numbers that are not a valid code.
    static func makerCode(vendor: Int) -> String? {
        let letters = [10, 5, 0].map { (vendor >> $0) & 0x1F }
        guard (0...0x7FFF).contains(vendor), letters.allSatisfy({ (1...26).contains($0) }) else { return nil }
        return String(decoding: letters.map { UInt8($0 + 64) }, as: UTF8.self)
    }

    private func onlineDisplayIDs() throws -> [CGDirectDisplayID] {
        var count: UInt32 = 0
        var status = CGGetOnlineDisplayList(0, nil, &count)
        guard status == .success else { throw CollectorError.systemCall(operation: "CGGetOnlineDisplayList", status: status.rawValue) }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        status = CGGetOnlineDisplayList(count, &ids, &count)
        guard status == .success else { throw CollectorError.systemCall(operation: "CGGetOnlineDisplayList", status: status.rawValue) }
        return Array(ids.prefix(Int(count)))
    }

    /// Maps display IDs to the names shown in System Settings. Mirrored displays have no entry.
    private func screenNames() -> [CGDirectDisplayID: String] {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        let pairs = NSScreen.screens.compactMap { screen in (screen.deviceDescription[key] as? CGDirectDisplayID).map { ($0, screen.localizedName) } }
        return Dictionary(pairs, uniquingKeysWith: { first, _ in first })
    }

    /// Reads external panels from Apple silicon framebuffers and from Intel display drivers.
    /// The built-in panel is left out so a virtual display with Apple's vendor ID cannot match it.
    private func externalPanels() throws -> [ConnectedPanel] {
        let framebuffers = try IORegistryEntry.services(ofClass: "IOMobileFramebuffer").compactMap { entry -> ConnectedPanel? in
            guard entry.property("external") == true else { return nil }
            let attributes: [String: Any]? = entry.property("DisplayAttributes")
            guard let product = attributes?["ProductAttributes"] as? [String: Any], let vendorID = product["LegacyManufacturerID"] as? Int, let productID = product["ProductID"] as? Int else { return nil }
            return ConnectedPanel(vendor: vendorID, product: productID, productName: product["ProductName"] as? String, connection: connectionName(of: entry), numericSerial: product["SerialNumber"] as? Int, serial: (product["AlphanumericSerialNumber"] as? String)?.nonBlank)
        }
        let intelDisplays = try IORegistryEntry.services(ofClass: "IODisplay").compactMap { entry -> ConnectedPanel? in
            guard !entry.conforms(to: "IOBacklightDisplay"), let vendorID: Int = entry.property("DisplayVendorID"), let productID: Int = entry.property("DisplayProductID") else { return nil }
            return ConnectedPanel(vendor: vendorID, product: productID, productName: nil)
        }
        return framebuffers + intelDisplays
    }

    /// Names the video signal the display receives, which differs from what the Mac sends when an adapter converts it.
    /// A monitor connected by USB-C receives DisplayPort.
    private func connectionName(of framebuffer: IORegistryEntry) -> String? {
        let transport: [String: Any]? = framebuffer.property("Transport")
        guard let connection = (transport?["Downstream"] as? String)?.nonBlank else { return nil }
        return connection == "DP" ? "DisplayPort" : connection
    }

    /// The display's UUID, which is more stable than its display number, or that number if there is no UUID.
    /// The UUID can still change when a monitor is connected through a different input.
    private func identifier(_ id: CGDirectDisplayID) -> String {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue(), let text = CFUUIDCreateString(kCFAllocatorDefault, uuid) as String? else { return String(id) }
        return text
    }

    private func makeDevice(_ id: CGDirectDisplayID, screenName: String?, panels: [ConnectedPanel]) -> Device {
        let vendor = Int(CGDisplayVendorNumber(id))
        let product = Int(CGDisplayModelNumber(id))
        let isBuiltIn = CGDisplayIsBuiltin(id) != 0
        let panel = isBuiltIn ? nil : ConnectedPanel.find(in: panels, vendor: vendor, product: product, numericSerial: Int(CGDisplaySerialNumber(id)))
        let isVirtual = !isBuiltIn && panel == nil
        var details: [String: DetailValue] = ["main": .flag(CGDisplayIsMain(id) != 0), "vendorID": .integer(vendor), "productID": .integer(product)]
        let mirroredID = CGDisplayMirrorsDisplay(id)
        if mirroredID != kCGNullDirectDisplay { details["mirrors"] = .text(identifier(mirroredID)) }
        if let serial = panel?.serial { details["serial"] = .text(serial) }
        if let mode = CGDisplayCopyDisplayMode(id) {
            details["renderedPixels"] = .text("\(mode.pixelWidth)x\(mode.pixelHeight)")
            details["resolution"] = .text("\(mode.width)x\(mode.height)")
            if mode.refreshRate > 0 { details["refreshHz"] = .number(mode.refreshRate) }
        }
        return Device(
            category: .display,
            name: screenName?.nonBlank ?? panel?.productName?.nonBlank ?? (isBuiltIn ? "Built-in Display" : "Display \(id)"),
            manufacturer: Self.makerCode(vendor: vendor),
            identifier: identifier(id),
            transport: isBuiltIn ? "Built-in" : isVirtual ? "Virtual" : panel?.connection ?? "External",
            isVirtual: isVirtual,
            details: details
        )
    }
}
