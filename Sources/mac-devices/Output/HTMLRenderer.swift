// Formats devices as one self-contained HTML page: a drawing of the Mac wired to each category, then a searchable list.
// All styles, icons and scripts are inline and the page blocks network requests, so the file works offline.
// Everything except search, filtering, copying and switching theme also works without JavaScript.
import Foundation

/// Renders devices as a standalone web page.
struct HTMLRenderer {
    /// The categories to show. They always appear in their declared order.
    let categories: Set<DeviceCategory>
    /// Why a category could not be read. Shown in the page because a saved file loses what was printed to stderr.
    let failures: [DeviceCategory: String]
    /// The Mac itself, described on both sides of its drawing.
    let system: SystemInfo
    let generatedAt: Date

    /// Readable labels for detail keys. A key that is not listed is shown as is.
    private static let labels = [
        "available": "Available", "chainPosition": "Chain position", "channels": "Channels", "disk": "Disk", "fileSystem": "File system",
        "hub": "Hub", "internal": "Internal", "kind": "Kind", "linkMbps": "Link speed", "macAddress": "MAC address", "mirrors": "Mirrors",
        "model": "Model", "mountPoint": "Mount point", "parent": "Parent", "productID": "Product ID", "readOnly": "Read only",
        "refreshHz": "Refresh rate", "removable": "Removable", "renderedPixels": "Rendered pixels", "resolution": "Resolution",
        "sampleRateHz": "Sample rate", "serial": "Serial", "size": "Size", "vendorID": "Vendor ID", "vendorProductID": "Vendor:product"
    ]

    /// Flags shown as a status beside the name instead of as a detail. A nil "off" text means false is not worth showing.
    private static let statuses: [(key: String, on: String, off: String?)] = [
        ("connected", "Connected", "Not connected"), ("linkUp", "Link up", "Link down"), ("default", "Default", nil), ("main", "Main display", nil)
    ]

    func render(_ devices: [Device]) -> String {
        let groups = DeviceCategory.allCases.filter(categories.contains).map { category in (category: category, devices: devices.filter { $0.category == category }) }
        let virtualCount = devices.count(where: \.isVirtual)
        return """
            <!DOCTYPE html>
            <html lang="en">
            <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <meta name="color-scheme" content="light dark">
            <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'">
            <title>Devices on this Mac</title>
            <style>
            \(HTMLAssets.style)
            </style>
            </head>
            <body>
            <header>
            <div class="top"><span>Devices on this Mac</span><div><time datetime="\(generatedAt.ISO8601Format())">\(generatedAt.formatted(date: .long, time: .shortened).htmlSafe)</time>\(themeButtons)</div></div>
            <div class="stage">
            \(identity)
            <div class="mac">
            <div class="lid"><div class="screen"><h1><b>\(devices.count)</b> \(devices.count == 1 ? "device" : "devices")</h1><p>\(devices.count - virtualCount) physical, \(virtualCount) virtual</p></div></div>
            <div class="deck"></div>
            </div>
            \(compute)
            </div>
            <nav aria-label="Device types" style="--n:\(groups.count)">
            \(cables(isPlugged: groups.map { !$0.devices.isEmpty }))
            <ul>
            \(groups.map { outlet($0.category, devices: $0.devices) }.joined(separator: "\n"))
            </ul>
            </nav>
            </header>
            \(toolbar(offersTypeFilter: virtualCount > 0 && virtualCount < devices.count))
            <main>
            \(groups.map { section($0.category, devices: $0.devices) }.joined(separator: "\n"))
            <p id="no-match" role="status" hidden>No devices match.</p>
            </main>
            <footer><p>This page can include the hostname, serial numbers and MAC addresses. Check it before sharing.</p><p><a href="\(PGM_URL)">\(PGM_NAME)</a> v\(PGM_VERSION)</p></footer>
            <script>
            \(HTMLAssets.script)
            </script>
            </body>
            </html>
            """
    }

    /// Which Mac this is, shown to the left of the drawing.
    private var identity: String {
        let hostname = system.hostname.map { "<li><b>\($0.htmlSafe)</b></li>" }
        let lines = [system.modelName, system.chip, system.memory.map { "\($0) memory" }, system.osVersion].compactMap { $0.map { "<li>\($0.htmlSafe)</li>" } }
        return "<ul class=\"identity\" aria-label=\"This Mac\">\(([hostname].compactMap { $0 } + lines).joined())</ul>"
    }

    /// The Mac's processors, shown to the right of the drawing.
    private var compute: String {
        let groups = system.coreGroupSummary.map { " (\($0.htmlSafe))" } ?? ""
        let lines = [(system.cpuCores, "CPU cores\(groups)"), (system.gpuCores, "GPU cores"), (system.neuralEngineCores, "ANE cores")].compactMap { count, label in
            count.map { "<li><b>\($0)</b> \(label)</li>" }
        }
        return "<ul class=\"compute\" aria-label=\"Processors\">\(lines.joined())</ul>"
    }

    /// Buttons that override the system's light or dark setting. The script reveals them.
    private var themeButtons: String {
        let buttons = [("light", "Light mode", HTMLAssets.sunIcon), ("dark", "Dark mode", HTMLAssets.moonIcon)].map { value, label, icon in
            "<button type=\"button\" value=\"\(value)\" aria-label=\"\(label)\" title=\"\(label)\">\(icon)</button>"
        }
        return "<div class=\"theme\" role=\"group\" aria-label=\"Theme\" hidden>\(buttons.joined())</div>"
    }

    /// Draws one cable per category from the Mac to its outlet. The drawing stretches to the width of the outlet row.
    private func cables(isPlugged: [Bool]) -> String {
        let center = Double(isPlugged.count) * 50
        let paths = isPlugged.enumerated().map { index, isPlugged in
            let end = Double(index) * 100 + 50
            let start = center + (end - center) * 0.14
            return "<path\(isPlugged ? "" : " class=\"empty\"") d=\"M\(start) 0C\(start) 75 \(end) 25 \(end) 100\"/>"
        }
        return "<svg class=\"cables\" viewBox=\"0 0 \(isPlugged.count * 100) 100\" preserveAspectRatio=\"none\" aria-hidden=\"true\">\(paths.joined())</svg>"
    }

    private func outlet(_ category: DeviceCategory, devices: [Device]) -> String {
        let virtualCount = devices.count(where: \.isVirtual)
        let note = failures[category] != nil ? "<em>not read</em>" : virtualCount > 0 ? "<em>\(virtualCount) virtual</em>" : ""
        return "<li><a\(devices.isEmpty ? " class=\"empty\"" : "") href=\"#\(category.rawValue)\"><i>\(icon(category))</i><span>\(category.title) <b>\(devices.count)</b>\(note)</span></a></li>"
    }

    /// The search and filter controls, which the script reveals. The type filter is left out when it would change nothing.
    private func toolbar(offersTypeFilter: Bool) -> String {
        let choices = [("", "All"), ("physical", "Physical"), ("virtual", "Virtual")].map { value, label in
            "<label><input type=\"radio\" name=\"type\" value=\"\(value)\"\(value.isEmpty ? " checked" : "")><span>\(label)</span></label>"
        }
        let typeFilter = offersTypeFilter ? "<fieldset><legend>Type</legend>\(choices.joined())</fieldset>" : ""
        return "<form id=\"tools\" role=\"search\" hidden><input id=\"search\" type=\"search\" placeholder=\"Search names, IDs and details\" aria-label=\"Search devices\" autocomplete=\"off\" spellcheck=\"false\">\(typeFilter)</form>"
    }

    private func section(_ category: DeviceCategory, devices: [Device]) -> String {
        let failure = failures[category].map { "<p class=\"failure\">Could not be read: \($0.htmlSafe)</p>" }
        let content = devices.isEmpty ? failure ?? "<p class=\"none\">None found</p>" : "<ul>\n\(devices.map(row).joined(separator: "\n"))\n</ul>"
        return """
            <section id="\(category.rawValue)">
            <h2>\(icon(category))<span>\(category.title)</span> <b>\(devices.count)</b></h2>
            \(content)
            </section>
            """
    }

    private func row(_ device: Device) -> String {
        let source = [device.manufacturer, device.transport].compactMap { $0?.htmlSafe }.joined(separator: " · ")
        let statusKeys = Self.statuses.map(\.key)
        let details = device.details.filter { !statusKeys.contains($0.key) }.sorted { $0.key < $1.key }
        let pairs = details.map { "<div><dt>\((Self.labels[$0.key] ?? $0.key).htmlSafe)</dt><dd>\(text(for: $0.value, key: $0.key).htmlSafe)</dd></div>" }.joined()
        return """
            <li data-type="\(device.isVirtual ? "virtual" : "physical")">
            <div class="who"><h3>\(device.name.htmlSafe)</h3><p>\(source)</p>\(tags(device))</div>
            <div class="facts">\(pairs.isEmpty ? "" : "<dl>\(pairs)</dl>")\(capacityMeter(device))</div>
            <div class="id"><code>\(device.identifier.htmlSafe)</code><button type="button" aria-label="Copy ID" title="Copy ID" hidden>\(HTMLAssets.copyIcon)</button></div>
            </li>
            """
    }

    private func tags(_ device: Device) -> String {
        var tags = device.isVirtual ? ["<span class=\"virtual\">Virtual</span>"] : []
        for status in Self.statuses {
            guard case .flag(let isOn) = device.details[status.key], let label = isOn ? status.on : status.off else { continue }
            tags.append("<span class=\"\(isOn ? "on" : "off")\">\(label)</span>")
        }
        return tags.isEmpty ? "" : "<p class=\"tags\">\(tags.joined())</p>"
    }

    /// A bar showing how full a volume is, or nothing when the device does not report both sizes.
    private func capacityMeter(_ device: Device) -> String {
        guard case .bytes(let size) = device.details["size"], case .bytes(let available) = device.details["available"], size > 0, (0...size).contains(available) else { return "" }
        // Rounded down so that a volume with any space left never reads as 100% used.
        let percentage = Int(Double(size - available) / Double(size) * 100)
        return "<div class=\"meter\"><div><i style=\"width:\(percentage)%\"></i></div><span>\(percentage)% used</span></div>"
    }

    /// The value with its unit, which the label no longer carries.
    private func text(for value: DetailValue, key: String) -> String {
        switch (key, value) {
        case ("sampleRateHz", .number(let rate)): "\(DetailValue.number(rate / 1000)) kHz"
        case ("refreshHz", _): "\(value) Hz"
        case ("linkMbps", _): "\(value) Mbps"
        default: value.description
        }
    }

    private func icon(_ category: DeviceCategory) -> String {
        "<svg class=\"icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\">\(HTMLAssets.iconShapes(for: category))</svg>"
    }
}
