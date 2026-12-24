// Tests the HTML page: which sections appear, escaping of hostile text, failure messages, and that nothing external is loaded.
import Foundation
import Testing
@testable import mac_devices

struct HTMLTests {
    private func render(_ devices: [Device], categories: Set<DeviceCategory>, failures: [DeviceCategory: String] = [:]) -> String {
        HTMLRenderer(categories: categories, failures: failures, generatedAt: Date(timeIntervalSince1970: 0)).render(devices)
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
        let page = render([device], categories: [.volume, .usb], failures: [.usb: hostile])
        #expect(!page.contains(hostile))
        // Name, manufacturer, identifier, transport, detail label, detail value and failure.
        #expect(page.components(separatedBy: "&lt;script&gt;&quot;&#39;&amp;").count - 1 == 7)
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

    @Test func pageLoadsNothingExternal() {
        let page = render([], categories: Set(DeviceCategory.allCases))
        #expect(page.contains("default-src 'none'"))
        for reference in ["src=", "<link", "@import", "url("] { #expect(!page.contains(reference)) }
    }
}
