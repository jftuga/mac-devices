// Lists Bluetooth devices paired with this Mac, with connected devices first.
// It reads the saved pairing list through IOBluetooth and does not scan for nearby devices.
import CoreBluetooth
import IOBluetooth

/// Collects paired Bluetooth devices.
struct BluetoothCollector: DeviceCollector {
    let label = "Bluetooth"
    let categories: Set<DeviceCategory> = [.bluetooth]

    func collect() throws -> [Device] {
        let paired = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []
        // Without this check, denied access would look the same as having no paired devices.
        if paired.isEmpty && [.denied, .restricted].contains(CBManager.authorization) { throw CollectorError.accessDenied(settingsPane: "Bluetooth") }
        // Each connection state is read once, so a device that connects meanwhile is not lost or repeated.
        let devices = paired.map { (isConnected: $0.isConnected(), source: $0) }
        return (devices.filter(\.isConnected) + devices.filter { !$0.isConnected }).map { makeDevice(from: $0.source, isConnected: $0.isConnected) }
    }

    private func makeDevice(from bluetoothDevice: IOBluetoothDevice, isConnected: Bool) -> Device {
        let address = bluetoothDevice.addressString ?? "unknown"
        var details: [String: DetailValue] = ["connected": .flag(isConnected)]
        if let kind = kind(major: Int(bluetoothDevice.deviceClassMajor), minor: Int(bluetoothDevice.deviceClassMinor)) { details["kind"] = .text(kind) }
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
    private func kind(major: Int, minor: Int) -> String? {
        switch major {
        case kBluetoothDeviceClassMajorComputer: "computer"
        case kBluetoothDeviceClassMajorPhone: "phone"
        case kBluetoothDeviceClassMajorAudio: "audio"
        case kBluetoothDeviceClassMajorPeripheral: peripheralKind(minor: minor)
        case kBluetoothDeviceClassMajorImaging: "imaging"
        case kBluetoothDeviceClassMajorWearable: "wearable"
        default: nil
        }
    }

    /// Reads the two high bits of the minor class, which mark keyboards and pointing devices.
    private func peripheralKind(minor: Int) -> String {
        switch minor & 0x30 {
        case 0x10: "keyboard"
        case 0x20: "pointing device"
        case 0x30: "keyboard and pointing device"
        default: "peripheral"
        }
    }
}
