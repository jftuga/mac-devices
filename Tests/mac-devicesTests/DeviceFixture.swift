// Builds sample devices so each test states only the values it checks.
@testable import mac_devices

/// Returns a device with placeholder values for anything not given.
func makeDevice(_ category: DeviceCategory, name: String = "Sample", isVirtual: Bool = false, details: [String: DetailValue] = [:]) -> Device {
    Device(category: category, name: name, manufacturer: nil, identifier: "id", transport: nil, isVirtual: isVirtual, details: details)
}
