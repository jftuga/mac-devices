// Formats the Mac's details and its devices as text for a terminal, with one aligned table per category.
// A table too wide for the window is written as a list of labels and values instead, because wrapped rows are hard to read.
// Requested categories with no devices are named at the end, so an empty result is explicit.
import Foundation

/// Renders devices for reading in a terminal.
struct TableRenderer {
    /// The categories to show. They always appear in their declared order.
    let categories: Set<DeviceCategory>
    /// Why a category could not be read. The reasons are printed to stderr, so only the categories are named here.
    let failures: [DeviceCategory: String]
    /// The Mac itself, or nil to leave it out.
    let system: SystemInfo?
    let terminal: Terminal

    /// Text in a table, with the plain form kept because color codes take no space on screen.
    private struct Cell {
        let plain: String
        let styled: String
    }

    /// One kind of value for every device in a category. A nil cell means the device has no such value.
    private struct Column {
        let label: String
        let cells: [Cell?]
    }

    func render(_ devices: [Device]) -> String {
        // The shell may use the C locale, where wide characters cannot be measured.
        setlocale(LC_CTYPE, "en_US.UTF-8")
        let shown = DeviceCategory.allCases.filter(categories.contains)
        let groups = shown.map { category in (category: category, devices: devices.filter { $0.category == category }) }
        let sections = groups.filter { !$0.devices.isEmpty }.map { section($0.category, devices: $0.devices) }
        let empty = groups.filter { $0.devices.isEmpty }.map(\.category)
        let notes = [note("None found", empty.filter { failures[$0] == nil }), note("Could not be read", empty.filter { failures[$0] != nil })].compactMap { $0 }.joined(separator: "\n")
        // With a single category, its heading already gives the count.
        let summary = shown.count > 1 ? [self.summary(devices)] : []
        return ([system.map(describe) ?? ""] + summary + sections + [notes]).filter { !$0.isEmpty }.joined(separator: "\n\n")
    }

    /// The Mac's identity on the left and its processors on the right, or below when the window is too narrow.
    private func describe(_ system: SystemInfo) -> String {
        let hostname = system.hostname.map { [terminal.styled($0.terminalSafe, .bold)] } ?? []
        let processor = [system.chip, system.memoryText].compactMap { $0 }.joined(separator: ", ").nonBlank
        let identity = [system.modelName, processor, system.osText].compactMap { $0?.terminalSafe }
        let countWidth = system.coreCounts.map { String($0.count).count }.max() ?? 0
        let cores = system.coreCounts.map { "\(padding(for: String($0.count), to: countWidth))\($0.count) \($0.label.terminalSafe)" }
        let identityWidth = (identity.map(\.terminalWidth).max() ?? 0) + 4
        guard !identity.isEmpty, fits(identityWidth + (cores.map(\.terminalWidth).max() ?? 0)) else { return (hostname + identity + cores).joined(separator: "\n") }
        let lines = (0..<max(identity.count, cores.count)).map { index in
            let left = index < identity.count ? identity[index] : ""
            return index < cores.count ? left + padding(for: left, to: identityWidth) + cores[index] : left
        }
        return (hostname + lines).joined(separator: "\n")
    }

    private func summary(_ devices: [Device]) -> String {
        let virtualCount = devices.count(where: \.isVirtual)
        return "\(devices.count) \(devices.count == 1 ? "device" : "devices"): \(devices.count - virtualCount) physical, \(virtualCount) virtual"
    }

    private func note(_ text: String, _ categories: [DeviceCategory]) -> String? {
        categories.isEmpty ? nil : "\(text): \(categories.map(\.title).joined(separator: ", "))"
    }

    private func section(_ category: DeviceCategory, devices: [Device]) -> String {
        let columns = columns(for: category, devices: devices)
        let lines = table(columns, rowCount: devices.count) ?? list(columns, rowCount: devices.count)
        return ([terminal.styled("\(category.title) (\(devices.count))", .bold)] + lines).joined(separator: "\n")
    }

    /// The columns that have a value for at least one device. The name is always first.
    private func columns(for category: DeviceCategory, devices: [Device]) -> [Column] {
        let details = devices.map(DeviceText.details)
        let detailColumns = DeviceText.ordered(Set(details.flatMap(\.keys))).map { key in
            Column(label: DeviceText.label(for: key), cells: details.map { cell($0[key].map { DeviceText.value($0, key: key) }) })
        }
        // Every paired Bluetooth device is attached by Bluetooth, so the heading already says it.
        let transports = category == .bluetooth ? [] : [Column(label: "Transport", cells: devices.map { cell($0.transport) })]
        let optional = [Column(label: "Status", cells: devices.map(status))] + detailColumns + transports + [Column(label: "Manufacturer", cells: devices.map { cell($0.manufacturer) })]
        return [Column(label: "Name", cells: devices.map { cell($0.name) })] + optional.filter { $0.cells.contains { $0 != nil } } + [Column(label: "ID", cells: devices.map { cell($0.identifier) })]
    }

    private func cell(_ text: String?) -> Cell? {
        text?.nonBlank.map { Cell(plain: $0.terminalSafe, styled: $0.terminalSafe) }
    }

    private func status(_ device: Device) -> Cell? {
        let statuses = DeviceText.statuses(of: device)
        guard !statuses.isEmpty else { return nil }
        let styled = statuses.map { $0.kind == .virtual ? terminal.styled($0.label, .yellow) : $0.label }
        return Cell(plain: statuses.map(\.label).joined(separator: ", "), styled: styled.joined(separator: ", "))
    }

    /// The lines of an aligned table, or nil when it is too wide for the window.
    private func table(_ columns: [Column], rowCount: Int) -> [String]? {
        let missing = Cell(plain: "-", styled: "-")
        let filled = columns.map { column in
            let header = column.label.uppercased()
            return [Cell(plain: header, styled: terminal.styled(header, .dim))] + column.cells.map { $0 ?? missing }
        }
        let widths = filled.map { cells in cells.map(\.plain.terminalWidth).max() ?? 0 }
        guard fits(widths.reduce(0) { $0 + $1 + 2 }) else { return nil }
        return (0...rowCount).map { row in
            let cells = zip(filled, widths).map { cells, width in cells[row].styled + padding(for: cells[row].plain, to: width) }
            // The last column is not padded, so lines have no trailing spaces.
            return "  " + (cells.dropLast() + [filled.last?[row].styled ?? ""]).joined(separator: "  ")
        }
    }

    /// The same values with one per line under each device's name. Missing values are left out.
    private func list(_ columns: [Column], rowCount: Int) -> [String] {
        let width = columns.dropFirst().map(\.label.terminalWidth).max() ?? 0
        return (0..<rowCount).flatMap { row in
            let values = columns.dropFirst().compactMap { column in
                column.cells[row].map { "    \(terminal.styled(column.label, .dim))\(padding(for: column.label, to: width))  \($0.styled)" }
            }
            return ["  \(terminal.styled(columns.first?.cells[row]?.plain ?? "-", .bold))"] + values
        }
    }

    private func fits(_ width: Int) -> Bool {
        terminal.width.map { width <= $0 } ?? true
    }

    /// The spaces needed after the text to fill the width.
    private func padding(for text: String, to width: Int) -> String {
        String(repeating: " ", count: max(0, width - text.terminalWidth))
    }
}
