// Tests the rules that decide whether a device is virtual, and the names given to transports.
import CoreAudio
import Testing
@testable import mac_devices

struct VirtualDetectionTests {
    @Test func panelMatchesTheSameVendorAndProduct() {
        let panel = ConnectedPanel(vendor: 4268, product: 16615, productName: nil)
        #expect(panel.matches(vendor: 4268, product: 16615))
        #expect(!panel.matches(vendor: 4268, product: 1))
        #expect(!panel.matches(vendor: 1, product: 16615))
    }

    @Test func panelWithAWideProductIDMatchesByVendor() {
        let panel = ConnectedPanel(vendor: 1552, product: 62_900_604_580_929, productName: nil)
        #expect(panel.matches(vendor: 1552, product: 41059))
        #expect(!panel.matches(vendor: 4268, product: 41059))
    }

    @Test func identicalPanelsAreToldApartBySerialNumber() {
        let panels = [makePanel(numericSerial: 1, serial: "A", connection: "HDMI"), makePanel(numericSerial: 2, serial: "B", connection: "DisplayPort")]
        let second = ConnectedPanel.find(in: panels, vendor: 4268, product: 16615, numericSerial: 2)
        #expect(second?.serial == "B")
        #expect(second?.connection == "DisplayPort")
    }

    @Test func indistinguishablePanelsLeaveOutUncertainDetails() {
        let panels = [makePanel(numericSerial: 0, serial: "A", connection: "HDMI"), makePanel(numericSerial: 0, serial: "B", connection: "DisplayPort")]
        let panel = ConnectedPanel.find(in: panels, vendor: 4268, product: 16615, numericSerial: 0)
        #expect(panel != nil)
        #expect(panel?.serial == nil)
        #expect(panel?.connection == nil)
    }

    @Test func panelLookupNeedsAMatchingModel() {
        let panels = [makePanel(numericSerial: 1, serial: "A", connection: "HDMI")]
        #expect(ConnectedPanel.find(in: panels, vendor: 4268, product: 16615, numericSerial: 9)?.serial == "A")
        #expect(ConnectedPanel.find(in: panels, vendor: 1, product: 16615, numericSerial: 1) == nil)
        #expect(ConnectedPanel.find(in: [], vendor: 4268, product: 16615, numericSerial: 1) == nil)
    }

    private func makePanel(numericSerial: Int, serial: String, connection: String) -> ConnectedPanel {
        ConnectedPanel(vendor: 4268, product: 16615, productName: "Sample", connection: connection, numericSerial: numericSerial, serial: serial)
    }

    @Test(arguments: [kAudioDeviceTransportTypeVirtual, kAudioDeviceTransportTypeAggregate, kAudioDeviceTransportTypeAutoAggregate])
    func softwareTransportsAreVirtual(code: UInt32) {
        #expect(TransportType(code: code).isVirtual)
    }

    @Test(arguments: [kAudioDeviceTransportTypeBuiltIn, kAudioDeviceTransportTypeUSB, kAudioDeviceTransportTypeUnknown])
    func otherTransportsArePhysical(code: UInt32) {
        #expect(!TransportType(code: code).isVirtual)
    }

    @Test(arguments: [(kAudioDeviceTransportTypeBluetooth, true), (kAudioDeviceTransportTypeBluetoothLE, true), (kAudioDeviceTransportTypeUSB, false), (kAudioDeviceTransportTypeBuiltIn, false)])
    func bluetoothTransportsAreRecognized(code: UInt32, expected: Bool) {
        #expect(TransportType(code: code).isBluetooth == expected)
    }

    @Test(arguments: [kAudioDeviceTransportTypeContinuityCaptureWired, kAudioDeviceTransportTypeContinuityCaptureWireless])
    func continuityTransportsShareOneName(code: UInt32) {
        #expect(TransportType(code: code).name == "Continuity")
        #expect(!TransportType(code: code).isVirtual)
    }

    @MainActor
    @Test(arguments: [("Bridge", true), ("VLAN", true), ("Bond", true), ("Ethernet", false), ("IEEE80211", false), ("Unknown", false)])
    func softwareNetworkInterfacesAreVirtual(type: String, expected: Bool) {
        #expect(NetworkCollector.isVirtual(type: type) == expected)
    }

    @Test(arguments: [("Virtual Interface", true, "Virtual"), ("USB", false, "USB"), ("Apple Fabric", false, "Apple Fabric")])
    func diskImagesAreVirtual(protocolName: String, isVirtual: Bool, transport: String) {
        #expect(DiskCatalog.isVirtual(protocolName: protocolName) == isVirtual)
        #expect(DiskCatalog.transportName(protocolName: protocolName) == transport)
    }

    @Test func transportNamesFallBackToTheRawCode() {
        #expect(TransportType(code: kAudioDeviceTransportTypeUnknown).name == nil)
        #expect(TransportType(code: 0x6F74_6872).name == "Other")
        #expect(TransportType(code: 0x7A7A_7A20).name == "zzz")
    }
}
