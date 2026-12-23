// Formats devices as aligned text tables grouped by category.
// Requested categories with no devices are still shown, so an empty result is explicit.
import Foundation

/// Renders devices for reading in a terminal.
struct TableRenderer {
    /// The categories to show. They always appear in their declared order.
    let categories: Set<DeviceCategory>

    private let headers = ["NAME", "TYPE", "TRANSPORT", "MANUFACTURER", "ID", "DETAILS"]

    func render(_ devices: [Device]) -> String {
        // The shell may use the C locale, where wide characters cannot be measured.
        setlocale(LC_CTYPE, "en_US.UTF-8")
        return DeviceCategory.allCases.filter(categories.contains).map { category in section(category, devices: devices.filter { $0.category == category }) }.joined(separator: "\n\n")
    }

    private func section(_ category: DeviceCategory, devices: [Device]) -> String {
        let title = "\(category.title) (\(devices.count))"
        guard !devices.isEmpty else { return title + "\n  none" }
        let rows = [headers] + devices.map(row)
        let widths = headers.indices.map { column in rows.map { $0[column].terminalWidth }.max() ?? 0 }
        let lines = rows.map { row in "  " + zip(row, widths).map(pad).joined(separator: "  ").trimmingTrailingSpaces() }
        return ([title] + lines).joined(separator: "\n")
    }

    private func row(_ device: Device) -> [String] {
        let details = device.details.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ", ")
        return [device.name, device.isVirtual ? "virtual" : "physical", device.transport ?? "-", device.manufacturer ?? "-", device.identifier, details].map(\.terminalSafe)
    }

    private func pad(_ text: String, to width: Int) -> String {
        text + String(repeating: " ", count: max(0, width - text.terminalWidth))
    }
}

private extension String {
    /// Removes the padding left after the last column.
    func trimmingTrailingSpaces() -> String {
        var result = self
        while result.hasSuffix(" ") { result.removeLast() }
        return result
    }
}
