// Tests that an empty Bluetooth list is only trusted when macOS allows access, and how device classes are named.
import CoreBluetooth
import IOBluetooth
import Testing
@testable import mac_devices

@MainActor
struct BluetoothAccessTests {
    @Test func allowedAccessIsNotAnError() {
        #expect(BluetoothCollector.accessError(for: .allowedAlways) == nil)
    }

    @Test(arguments: [CBManagerAuthorization.denied, .restricted])
    func refusedAccessIsReportedAsDenied(authorization: CBManagerAuthorization) {
        #expect(BluetoothCollector.accessError(for: authorization)?.description.hasPrefix("access denied") == true)
    }

    @Test func undecidedAccessIsReportedAsNotGranted() {
        #expect(BluetoothCollector.accessError(for: .notDetermined)?.description.hasPrefix("access not granted") == true)
    }

    @Test(arguments: [(kBluetoothDeviceClassMajorComputer, "Computer"), (kBluetoothDeviceClassMajorPhone, "Phone"), (kBluetoothDeviceClassMajorAudio, "Audio"), (kBluetoothDeviceClassMajorImaging, "Imaging"), (kBluetoothDeviceClassMajorWearable, "Wearable")])
    func deviceClassesAreNamed(major: Int, expected: String) {
        #expect(BluetoothCollector.kind(major: major, minor: 0) == expected)
    }

    /// The low bits of the minor class give a more specific type, which must not change the name.
    @Test(arguments: [(0x10, "Keyboard"), (0x20, "Pointing device"), (0x25, "Pointing device"), (0x30, "Keyboard and pointing device"), (0x02, "Peripheral")])
    func peripheralsAreNamedByTheirHighBits(minor: Int, expected: String) {
        #expect(BluetoothCollector.kind(major: kBluetoothDeviceClassMajorPeripheral, minor: minor) == expected)
    }

    @Test func unknownDeviceClassHasNoName() {
        #expect(BluetoothCollector.kind(major: kBluetoothDeviceClassMajorMiscellaneous, minor: 0) == nil)
    }
}
