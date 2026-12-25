// Tests the names and types used in JSON, and how values from macOS are cleaned up and worded.
import Foundation
import Testing
@testable import mac_devices

struct OutputTests {
    @Test func jsonUsesFlagNamesAndNativeTypes() throws {
        let report = try json([makeDevice(.audioOutput, details: ["size": .bytes(1000), "default": .flag(true)])], categories: [.audioOutput], system: nil)
        let objects = try #require(report["devices"] as? [[String: Any]])
        let details = try #require(objects.first?["details"] as? [String: Any])
        #expect(objects.first?["category"] as? String == "audio-outputs")
        #expect(details["size"] as? Int == 1000)
        #expect(details["default"] as? Bool == true)
        #expect(report["system"] == nil)
    }

    @Test func jsonDescribesTheMac() throws {
        let report = try json([], categories: [], system: SystemInfo(hostname: "studio", memory: 34_359_738_368, osVersion: "26.7.3", coreGroups: [CoreGroup(name: "Performance", count: 4)]))
        let system = try #require(report["system"] as? [String: Any])
        #expect(system["hostname"] as? String == "studio")
        #expect(system["memory"] as? Int == 34_359_738_368)
        #expect(system["osVersion"] as? String == "26.7.3")
        #expect((system["coreGroups"] as? [[String: Any]])?.first?["count"] as? Int == 4)
        // Values macOS did not report, and devices that were not requested, are left out.
        #expect(system["gpuCores"] == nil)
        #expect(report["devices"] == nil)
    }

    @Test func jsonKeepsAnEmptyListOfRequestedDevices() throws {
        #expect(try (json([], categories: [.usb], system: nil)["devices"] as? [Any])?.isEmpty == true)
    }

    private func json(_ devices: [Device], categories: Set<DeviceCategory>, system: SystemInfo?) throws -> [String: Any] {
        let text = try JSONRenderer(categories: categories, system: system).render(devices)
        return try #require(try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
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
