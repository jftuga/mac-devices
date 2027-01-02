// Lists Bluetooth devices paired with this Mac.
// It reads the saved pairing list through IOBluetooth and does not scan for nearby devices.
import CoreBluetooth
import IOBluetooth

/// Collects paired Bluetooth devices.
struct BluetoothCollector: DeviceCollector {
    let label = "Bluetooth"
    let categories: Set<DeviceCategory> = [.bluetooth]

    func collect() throws -> [Device] {
        let paired = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []
        // Without access, macOS returns an empty list, which would look the same as having no paired devices.
        if paired.isEmpty, let error = Self.accessError(for: CBManager.authorization) { throw error }
        return paired.map(makeDevice)
    }

    /// Explains why an empty list cannot be trusted, or returns nil when access is allowed.
    static func accessError(for authorization: CBManagerAuthorization) -> CollectorError? {
        switch authorization {
        case .allowedAlways: nil
        case .denied, .restricted: .accessDenied(settingsPane: "Bluetooth")
        case .notDetermined: .accessNotGranted(settingsPane: "Bluetooth")
        @unknown default: .accessNotGranted(settingsPane: "Bluetooth")
        }
    }

    private func makeDevice(from bluetoothDevice: IOBluetoothDevice) -> Device {
        let address = bluetoothDevice.addressString ?? "unknown"
        var details: [String: DetailValue] = ["connected": .flag(bluetoothDevice.isConnected())]
        if let kind = Self.kind(major: Int(bluetoothDevice.deviceClassMajor), minor: Int(bluetoothDevice.deviceClassMinor)) { details["kind"] = .text(kind) }
        return Device(
            category: .bluetooth,
            name: bluetoothDevice.name?.nonBlank ?? address,
            manufacturer: nil,
            identifier: address,
            transport: "Bluetooth",
            isVirtual: false,
            details: details
        )
    }

    /// Names the Bluetooth device class, or returns nil when the device does not report one.
    static func kind(major: Int, minor: Int) -> String? {
        switch major {
        case kBluetoothDeviceClassMajorComputer: "Computer"
        case kBluetoothDeviceClassMajorPhone: "Phone"
        case kBluetoothDeviceClassMajorAudio: "Audio"
        case kBluetoothDeviceClassMajorPeripheral: peripheralKind(minor: minor)
        case kBluetoothDeviceClassMajorImaging: "Imaging"
        case kBluetoothDeviceClassMajorWearable: "Wearable"
        default: nil
        }
    }

    /// Reads the two high bits of the minor class, which mark keyboards and pointing devices.
    private static func peripheralKind(minor: Int) -> String {
        switch minor & 0x30 {
        case 0x10: "Keyboard"
        case 0x20: "Pointing device"
        case 0x30: "Keyboard and pointing device"
        default: "Peripheral"
        }
    }
}
