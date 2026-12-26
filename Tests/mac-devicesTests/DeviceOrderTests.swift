// Tests the order devices are listed in, including the categories that do not sort by name.
import Testing
@testable import mac_devices

struct DeviceOrderTests {
    @Test func categoriesFollowTheirDeclaredOrder() {
        let devices = DeviceCategory.allCases.reversed().map { makeDevice($0) }
        #expect(DeviceOrder.sorted(devices).map(\.category) == DeviceCategory.allCases)
    }

    @Test(arguments: [DeviceCategory.camera, .microphone, .audioOutput, .display, .volume])
    func namesIgnoreCaseAndCompareNumbersByValue(category: DeviceCategory) {
        let devices = ["Mic 10", "Zoom", "mic 2", "alpha"].map { makeDevice(category, name: $0) }
        #expect(DeviceOrder.sorted(devices).map(\.name) == ["alpha", "mic 2", "Mic 10", "Zoom"])
    }

    @Test(arguments: [DeviceCategory.camera, .microphone, .audioOutput, .display, .thunderbolt, .bluetooth])
    func identifiersSettleRepeatedNames(category: DeviceCategory) {
        #expect(sortedIDs(["c8", "6c", "a0"].map { makeDevice(category, identifier: $0) }) == ["6c", "a0", "c8"])
    }

    @Test func volumesWithTheSameNameCompareDiskNumbersByValue() {
        #expect(sortedIDs(["/dev/disk10s1", "/dev/disk4s1"].map { makeDevice(.volume, identifier: $0) }) == ["/dev/disk4s1", "/dev/disk10s1"])
    }

    @Test func disksCompareNumbersByValue() {
        #expect(sortedIDs(["disk10", "disk2", "disk0"].map { makeDevice(.disk, identifier: $0) }) == ["disk0", "disk2", "disk10"])
    }

    @Test func usbDevicesFollowTheirHub() {
        let ids = ["0x00200000", "0x001a0000", "0x00110000", "0x00100000"]
        #expect(sortedIDs(ids.map { makeDevice(.usb, identifier: $0) }) == ids.reversed())
    }

    @Test func thunderboltDevicesFollowTheChain() {
        let devices = [
            makeDevice(.thunderbolt, name: "Alpha", identifier: "1", details: ["chainPosition": .integer(2)]),
            makeDevice(.thunderbolt, name: "Zulu", identifier: "2", details: ["chainPosition": .integer(1)]),
            makeDevice(.thunderbolt, name: "Mike", identifier: "3", details: ["chainPosition": .integer(1)])
        ]
        #expect(sortedIDs(devices) == ["3", "2", "1"])
    }

    @Test func connectedBluetoothDevicesComeFirst() {
        let devices = [
            makeDevice(.bluetooth, name: "Alpha", identifier: "1", details: ["connected": .flag(false)]),
            makeDevice(.bluetooth, name: "Zulu", identifier: "2", details: ["connected": .flag(true)]),
            makeDevice(.bluetooth, name: "Mike", identifier: "3", details: ["connected": .flag(true)])
        ]
        #expect(sortedIDs(devices) == ["3", "2", "1"])
    }

    @Test func networkInterfacesWithALinkComeFirst() {
        // An interface whose link state is not reported comes between those with and without a link.
        let devices = [
            makeDevice(.network, identifier: "en10", details: ["linkUp": .flag(false)]),
            makeDevice(.network, identifier: "en2"),
            makeDevice(.network, identifier: "en5", details: ["linkUp": .flag(true)]),
            makeDevice(.network, identifier: "bridge0", details: ["linkUp": .flag(false)])
        ]
        #expect(sortedIDs(devices) == ["en5", "en2", "bridge0", "en10"])
    }

    private func sortedIDs(_ devices: [Device]) -> [String] {
        DeviceOrder.sorted(devices).map(\.identifier)
    }
}
