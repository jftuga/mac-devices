// Tests both output formats: table layout, unsafe text, and the names and types used in JSON.
import Foundation
import Testing
@testable import mac_devices

struct OutputTests {
    @Test func tableShowsRequestedCategoriesOnly() {
        let table = TableRenderer(categories: [.usb, .camera]).render([makeDevice(.camera, name: "Cam")])
        #expect(table.hasPrefix("Cameras (1)\n"))
        #expect(table.hasSuffix("\n\nUSB (0)\n  none"))
        #expect(!table.contains("Displays"))
    }

    @Test func tableAlignsWideCharacters() throws {
        let table = TableRenderer(categories: [.volume]).render([makeDevice(.volume, name: "日本語🎧"), makeDevice(.volume, name: "12345678")])
        let rows = table.split(separator: "\n").suffix(2)
        // Four characters that each take two columns need the same padding as eight narrow ones.
        #expect(rows.first?.hasPrefix("  日本語🎧  physical") == true)
        #expect(rows.last?.hasPrefix("  12345678  physical") == true)
    }

    @Test func tableNeutralizesHostileNames() {
        let table = TableRenderer(categories: [.volume]).render([makeDevice(.volume, name: "a\u{1B}[31m\nFAKE\u{202E}\u{2028}b")])
        #expect(table.split(separator: "\n").count == 3)
        #expect(table.contains("a\u{FFFD}[31m\u{FFFD}FAKE\u{FFFD}\u{FFFD}b"))
    }

    @Test func jsonUsesFlagNamesAndNativeTypes() throws {
        let json = try JSONRenderer().render([makeDevice(.audioOutput, details: ["size": .bytes(1000), "default": .flag(true)])])
        let objects = try #require(try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [[String: Any]])
        let details = try #require(objects.first?["details"] as? [String: Any])
        #expect(objects.first?["category"] as? String == "audio-outputs")
        #expect(details["size"] as? Int == 1000)
        #expect(details["default"] as? Bool == true)
    }

    @MainActor
    @Test(arguments: [
        ("//guest:@server.local/home", "//guest@server.local/home"),
        ("//user:secret@server/share", "//user@server/share"),
        ("//user:a:b@c@server/share", "//user@server/share"),
        ("https://user:secret@server:8080/dav", "https://user@server:8080/dav"),
        ("//user@server:445/share", "//user@server:445/share"),
        ("//server/a:b@c", "//server/a:b@c"),
        ("server:/export", "server:/export"),
        ("/dev/disk3s1", "/dev/disk3s1")
    ])
    func passwordsAreRemovedFromNetworkAddresses(source: String, expected: String) {
        #expect(VolumeCollector.removingPassword(from: source) == expected)
    }

    @Test func zeroBytesAreWrittenAsADigit() {
        #expect(DetailValue.bytes(0).description.contains("0"))
    }

    @Test(arguments: [("Apple Inc.", "Apple Inc."), (" DEL ", "DEL"), ("Unknown", nil), ("Unknown Manufacturer", nil), ("unknown", nil), (" ", nil)] as [(String, String?)])
    func placeholderManufacturersAreMissing(text: String, expected: String?) {
        #expect(text.manufacturerName == expected)
    }

    @MainActor
    @Test(arguments: [(4268, "DEL"), (1552, "APP"), (0, nil), (0x7FFF, nil), (0x756E_6B6E, nil), (0x1_0000 + 4268, nil)] as [(Int, String?)])
    func makerCodesAreDecoded(vendor: Int, expected: String?) {
        #expect(DisplayCollector.makerCode(vendor: vendor) == expected)
    }

    @Test(arguments: [("  Disk  ", "Disk"), (" \n", nil), ("", nil)] as [(String, String?)])
    func nonBlankTrimsText(text: String, expected: String?) {
        #expect(text.nonBlank == expected)
    }
}
