// Declares the interface every device source implements.
// One collector may report several categories, such as microphones and audio outputs.

/// Reads one family of devices from macOS.
@MainActor
protocol DeviceCollector {
    /// Short label used in error messages.
    var label: String { get }

    /// Every category this collector can report.
    var categories: Set<DeviceCategory> { get }

    /// Returns the devices currently known to macOS.
    func collect() throws -> [Device]
}
