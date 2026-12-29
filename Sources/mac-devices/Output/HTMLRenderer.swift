// Formats devices as one self-contained HTML page: a drawing of the Mac wired to each category, then a searchable list.
// All styles, icons and scripts are inline and the page blocks network requests, so the file works offline.
// Everything except search, filtering, copying, switching theme and unfolding for print also works without JavaScript.
import Foundation

/// Renders devices as a standalone web page.
struct HTMLRenderer {
    /// The categories to show. They always appear in their declared order.
    let categories: Set<DeviceCategory>
    /// Why a category could not be read. Shown in the page because a saved file loses what was printed to stderr.
    let failures: [DeviceCategory: String]
    /// The Mac itself, described on both sides of its drawing, or nil to leave it out.
    let system: SystemInfo?
    let generatedAt: Date

    /// A category and its devices.
    private typealias Group = (category: DeviceCategory, devices: [Device])

    func render(_ devices: [Device]) -> String {
        let groups: [Group] = DeviceCategory.allCases.filter(categories.contains).map { category in (category: category, devices: devices.filter { $0.category == category }) }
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
            \(system.map(identity) ?? "")
            <div class="mac">
            <div class="lid"><div class="screen">\(groups.isEmpty ? "<h1>This Mac</h1>" : deviceCount(devices))</div></div>
            <div class="deck"></div>
            </div>
            \(system.map(compute) ?? "")
            </div>
            \(groups.isEmpty ? "" : navigation(groups))
            </header>
            \(groups.isEmpty ? "" : list(groups))
            <footer><p>This page can include the hostname, serial numbers and MAC addresses. Check it before sharing.</p><p><a href="\(PGM_URL)">\(PGM_NAME)</a> v\(PGM_VERSION)</p></footer>
            <script>
            \(HTMLAssets.themeScript)
            \(groups.isEmpty ? "" : HTMLAssets.deviceScript)
            </script>
            </body>
            </html>
            """
    }

    /// The number of devices, shown on the screen of the drawing.
    private func deviceCount(_ devices: [Device]) -> String {
        let virtualCount = devices.count(where: \.isVirtual)
        return "<h1><b>\(devices.count)</b> \(devices.count == 1 ? "device" : "devices")</h1><p>\(devices.count - virtualCount) physical, \(virtualCount) virtual</p>"
    }

    /// The cables and the outlets they lead to, which link to each category.
    private func navigation(_ groups: [Group]) -> String {
        """
        <nav aria-label="Device types" style="--n:\(groups.count)">
        \(cables(isPlugged: groups.map { !$0.devices.isEmpty }))
        <ul>
        \(groups.map { outlet($0.category, devices: $0.devices) }.joined(separator: "\n"))
        </ul>
        </nav>
        """
    }

    /// The searchable list of devices, with its controls.
    private func list(_ groups: [Group]) -> String {
        let types = Set(groups.flatMap(\.devices).map(\.isVirtual))
        return """
            \(toolbar(groups, offersTypeFilter: types.count == 2))
            <main>
            \(groups.map { section($0.category, devices: $0.devices) }.joined(separator: "\n"))
            <p id="no-match" role="status" hidden>No devices match.</p>
            </main>
            """
    }

    /// Which Mac this is, shown to the left of the drawing.
    private func identity(_ system: SystemInfo) -> String {
        let hostname = system.hostname.map { "<li><b>\($0.htmlSafe)</b></li>" }
        let lines = [system.modelName, system.chip, system.memoryText, system.osText].compactMap { $0.map { "<li>\($0.htmlSafe)</li>" } }
        return "<ul class=\"identity\" aria-label=\"This Mac\">\(([hostname].compactMap { $0 } + lines).joined())</ul>"
    }

    /// The Mac's processors, shown to the right of the drawing.
    private func compute(_ system: SystemInfo) -> String {
        let lines = system.coreCounts.map { "<li><b>\($0.count)</b> \($0.label.htmlSafe)</li>" }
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

    /// The search and filter controls, which the script reveals. Filters that would change nothing are left out.
    private func toolbar(_ groups: [Group], offersTypeFilter: Bool) -> String {
        let choices = [("", "All"), ("physical", "Physical"), ("virtual", "Virtual")].map { value, label in
            "<label><input type=\"radio\" name=\"type\" value=\"\(value)\"\(value.isEmpty ? " checked" : "")><span>\(label)</span></label>"
        }
        let typeFilter = offersTypeFilter ? "<fieldset><legend>Type</legend>\(choices.joined())</fieldset>" : ""
        return "<form id=\"tools\" role=\"search\" hidden><input id=\"search\" type=\"search\" placeholder=\"Search names, IDs and details\" aria-label=\"Search devices\" autocomplete=\"off\" spellcheck=\"false\">\(typeFilter)\(groups.count > 1 ? categoryFilter(groups) : "")</form>"
    }

    /// A checkbox that shows or hides each category, with buttons that change all of them.
    private func categoryFilter(_ groups: [Group]) -> String {
        let choices = groups.map { category, devices in
            "<label\(devices.isEmpty ? " class=\"empty\"" : "")><input type=\"checkbox\" name=\"category\" value=\"\(category.rawValue)\" checked><span>\(category.shortTitle)</span></label>"
        }
        let buttons = [("all", "All", "Show all device types"), ("none", "None", "Show none of the device types")].map { value, label, description in
            "<button type=\"button\" value=\"\(value)\" aria-label=\"\(description)\" title=\"\(description)\">\(label)</button>"
        }
        return "<fieldset id=\"categories\"><legend>Device types</legend>\(choices.joined())<div>\(buttons.joined())</div></fieldset>"
    }

    private func section(_ category: DeviceCategory, devices: [Device]) -> String {
        let failure = failures[category].map { "<p class=\"failure\">Could not be read: \($0.htmlSafe)</p>" }
        let content = devices.isEmpty ? failure ?? "<p class=\"none\">None found</p>" : rows(devices)
        return """
            <section id="\(category.rawValue)">
            <h2>\(icon(category))<span>\(category.title)</span> <b>\(devices.count)</b></h2>
            \(content)
            </section>
            """
    }

    /// The rows of a category. Devices that are not connected or have no link are folded away below the others.
    private func rows(_ devices: [Device]) -> String {
        let inactive = devices.compactMap { device in DeviceText.inactiveLabel(of: device).map { (device: device, label: $0) } }
        let active = devices.filter { DeviceText.inactiveLabel(of: $0) == nil }
        // Each category has at most one such status, so the first label describes them all.
        let folded = inactive.first.map { "<details>\n<summary>\($0.label) (<b>\(inactive.count)</b>)</summary>\n\(rowList(inactive.map(\.device)))\n</details>" }
        // One element around both keeps them in the same column of the section.
        return "<div>\n\([active.isEmpty ? nil : rowList(active), folded].compactMap { $0 }.joined(separator: "\n"))\n</div>"
    }

    private func rowList(_ devices: [Device]) -> String {
        "<ul>\n\(devices.map(row).joined(separator: "\n"))\n</ul>"
    }

    private func row(_ device: Device) -> String {
        let source = [device.manufacturer, device.transport].compactMap { $0?.htmlSafe }.joined(separator: " · ")
        let details = DeviceText.details(of: device).sorted { $0.key < $1.key }
        let pairs = details.map { "<div><dt>\(DeviceText.label(for: $0.key).htmlSafe)</dt><dd>\(DeviceText.value($0.value, key: $0.key).htmlSafe)</dd></div>" }.joined()
        return """
            <li data-type="\(device.isVirtual ? "virtual" : "physical")">
            <div class="who"><h3>\(device.name.htmlSafe)</h3><p>\(source)</p>\(tags(device))</div>
            <div class="facts">\(pairs.isEmpty ? "" : "<dl>\(pairs)</dl>")\(capacityMeter(device))</div>
            <div class="id"><code>\(device.identifier.htmlSafe)</code><button type="button" aria-label="Copy ID" title="Copy ID" hidden>\(HTMLAssets.copyIcon)</button></div>
            </li>
            """
    }

    private func tags(_ device: Device) -> String {
        let tags = DeviceText.statuses(of: device).map { "<span class=\"\($0.kind.rawValue)\">\($0.label)</span>" }
        return tags.isEmpty ? "" : "<p class=\"tags\">\(tags.joined())</p>"
    }

    /// A bar showing how full a volume is, or nothing when the device does not report both sizes.
    private func capacityMeter(_ device: Device) -> String {
        guard case .bytes(let size) = device.details["size"], case .bytes(let available) = device.details["available"], size > 0, (0...size).contains(available) else { return "" }
        // Rounded down so that a volume with any space left never reads as 100% used.
        let percentage = Int(Double(size - available) / Double(size) * 100)
        return "<div class=\"meter\"><div><i style=\"width:\(percentage)%\"></i></div><span>\(percentage)% used</span></div>"
    }

    private func icon(_ category: DeviceCategory) -> String {
        "<svg class=\"icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\">\(HTMLAssets.iconShapes(for: category))</svg>"
    }
}
