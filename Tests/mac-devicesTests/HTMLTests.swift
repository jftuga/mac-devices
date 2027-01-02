// Tests the HTML page: which sections appear, escaping of hostile text, failure messages, and that nothing external is loaded.
import Foundation
import Testing
@testable import mac_devices

struct HTMLTests {
    private func render(_ devices: [Device], categories: Set<DeviceCategory>, failures: [DeviceCategory: String] = [:], system: SystemInfo? = SystemInfo()) -> String {
        HTMLRenderer(categories: categories, failures: failures, system: system, generatedAt: Date(timeIntervalSince1970: 0)).render(devices)
    }

    @Test func pageShowsRequestedCategoriesOnly() {
        let page = render([makeDevice(.camera, name: "Cam")], categories: [.usb, .camera])
        #expect(page.hasPrefix("<!DOCTYPE html>"))
        #expect(page.contains("<h3>Cam</h3>"))
        #expect(page.contains("<section id=\"usb\">"))
        #expect(page.contains("None found"))
        #expect(!page.contains("<section id=\"displays\">"))
    }

    @Test func hostileTextIsEscapedEverywhere() {
        let hostile = "<script>\"'&"
        let device = Device(category: .volume, name: hostile, manufacturer: hostile, identifier: hostile, transport: hostile, isVirtual: false, details: [hostile: .text(hostile)])
        let page = render([device], categories: [.volume, .usb], failures: [.usb: hostile], system: SystemInfo(hostname: hostile, modelName: hostile, chip: hostile))
        #expect(!page.contains(hostile))
        // Name, manufacturer, identifier, transport, detail label, detail value, failure, hostname, model and chip.
        #expect(page.components(separatedBy: "&lt;script&gt;&quot;&#39;&amp;").count - 1 == 10)
    }

    @Test(arguments: [("a & b", "a &amp; b"), ("<\u{301}b", "&lt;\u{301}b"), ("a\u{202E}\u{1B}b", "a\u{FFFD}\u{FFFD}b"), ("日本語🎧", "日本語🎧")])
    func textIsMadeSafeForHTML(text: String, expected: String) {
        #expect(text.htmlSafe == expected)
    }

    @Test func failureReplacesTheEmptyMessage() {
        let page = render([], categories: [.bluetooth], failures: [.bluetooth: "access denied"])
        #expect(page.contains("Could not be read: access denied"))
        #expect(!page.contains("None found"))
    }

    @Test(arguments: [(1000, 250, "75% used"), (1000, 1000, "0% used"), (1000, 3, "99% used"), (1000, 0, "100% used"), (0, 0, nil), (1000, 2000, nil)] as [(Int, Int, String?)])
    func capacityIsShownOnlyWhenSizesMakeSense(size: Int, available: Int, expected: String?) {
        let page = render([makeDevice(.volume, details: ["size": .bytes(size), "available": .bytes(available)])], categories: [.volume])
        #expect(page.contains("% used") == (expected != nil))
        if let expected { #expect(page.contains(expected)) }
    }

    @Test(arguments: [(.network, "linkUp", "Link down"), (.bluetooth, "connected", "Not connected")] as [(DeviceCategory, String, String)])
    func inactiveDevicesAreFoldedAway(category: DeviceCategory, key: String, label: String) throws {
        let states: [(name: String, details: [String: DetailValue])] = [("Active", [key: .flag(true)]), ("Unknown", [:]), ("Idle 1", [key: .flag(false)]), ("Idle 2", [key: .flag(false)])]
        let page = render(states.map { makeDevice(category, name: $0.name, details: $0.details) }, categories: [category])
        let parts = page.components(separatedBy: "<details>")
        try #require(parts.count == 2)
        for name in ["Active", "Unknown"] { #expect(parts[0].contains("<h3>\(name)</h3>")) }
        for name in ["Idle 1", "Idle 2"] { #expect(parts[1].contains("<h3>\(name)</h3>")) }
        #expect(parts[1].contains("<summary>\(label) (<b>2</b>)</summary>"))
        #expect(parts[0].contains("</span> <b>4</b></h2>"))
    }

    @Test func sectionWithOnlyInactiveDevicesIsStillFolded() {
        let page = render([makeDevice(.bluetooth, details: ["connected": .flag(false)])], categories: [.bluetooth])
        #expect(page.contains("<div>\n<details>\n<summary>Not connected (<b>1</b>)</summary>"))
    }

    @Test func devicesWithoutAnInactiveStateAreNotFolded() {
        let page = render([makeDevice(.audioOutput, details: ["default": .flag(false)]), makeDevice(.display, details: ["main": .flag(false)])], categories: [.audioOutput, .display])
        #expect(!page.contains("<details>"))
    }

    @Test func macIsDescribedBesideItsDrawing() {
        let groups = [CoreGroup(name: "Efficiency", count: 6), CoreGroup(name: "Performance", count: 4)]
        let page = render([], categories: [.usb], system: SystemInfo(hostname: "studio", chip: "Apple M4", memory: 34_359_738_368, osVersion: "26.7.3", cpuCores: 10, coreGroups: groups, gpuCores: 10, neuralEngineCores: 16))
        for line in ["<b>studio</b>", "<li>Apple M4</li>", "<li>32 GB memory</li>", "<li>macOS 26.7.3</li>", "<b>10</b> CPU cores (6E/4P)", "<b>10</b> GPU cores", "<b>16</b> Neural Engine cores"] { #expect(page.contains(line)) }
    }

    @Test func missingSystemValuesAreLeftOut() {
        let page = render([], categories: [.usb], system: SystemInfo(cpuCores: 8))
        #expect(page.contains("<b>8</b> CPU cores</li>"))
        for text in ["GPU cores", "Neural Engine cores", " memory</li>"] { #expect(!page.contains(text)) }
    }

    @Test func macIsLeftOutWhenNotRequested() {
        let page = render([], categories: [.usb], system: nil)
        #expect(!page.contains("class=\"identity\""))
        #expect(!page.contains("class=\"compute\""))
        #expect(page.contains("<b>0</b> devices"))
    }

    @Test func pageForTheMacAloneHasNoDeviceList() {
        let page = render([], categories: [], system: SystemInfo(hostname: "studio"))
        #expect(page.contains("<b>studio</b>"))
        // The device script would fail without the elements it controls.
        for text in ["0</b> devices", "<nav", "<main>", "id=\"tools\"", "getElementById('tools')"] { #expect(!page.contains(text)) }
    }

    @Test(arguments: [([true, false], true), ([true, true], false), ([false], false), ([], false)])
    func typeFilterIsOfferedOnlyWhenItWouldChangeSomething(areVirtual: [Bool], isOffered: Bool) {
        let page = render(areVirtual.map { makeDevice(.disk, isVirtual: $0) }, categories: [.disk])
        #expect(page.contains("<fieldset>") == isOffered)
    }

    @Test func everyCategoryHasACheckedCheckbox() {
        let page = render([makeDevice(.volume)], categories: Set(DeviceCategory.allCases))
        #expect(page.components(separatedBy: "<input type=\"checkbox\"").count - 1 == DeviceCategory.allCases.count)
        #expect(page.contains("<label><input type=\"checkbox\" name=\"category\" value=\"volumes\" checked><span>Volumes</span></label>"))
        #expect(page.contains("<label class=\"empty\"><input type=\"checkbox\" name=\"category\" value=\"network\" checked><span>Network</span></label>"))
    }

    @Test func categoryFilterCoversOnlyRequestedCategories() {
        let page = render([], categories: [.usb, .camera])
        #expect(page.components(separatedBy: "<input type=\"checkbox\"").count - 1 == 2)
        #expect(!render([], categories: [.usb]).contains("<fieldset id=\"categories\">"))
    }

    @Test func pageLoadsNothingExternal() {
        let page = render([], categories: Set(DeviceCategory.allCases))
        #expect(page.contains("default-src 'none'"))
        for reference in ["src=", "<link", "@import", "url("] { #expect(!page.contains(reference)) }
    }
}
