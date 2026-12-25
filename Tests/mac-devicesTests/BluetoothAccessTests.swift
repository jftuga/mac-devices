// Tests that an empty Bluetooth list is only trusted when macOS allows access.
import CoreBluetooth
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
}
