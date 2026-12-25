// Describes the Mac itself, as opposed to the devices attached to it.
// Only the HTML page shows this. Values that macOS does not report are nil and are left out of the page.

/// A group of identical CPU cores, such as the efficiency cores.
struct CoreGroup {
    /// The name macOS gives the group, such as "Performance".
    let name: String
    let count: Int
}

/// The identity and compute hardware of the Mac.
struct SystemInfo {
    var hostname: String?
    /// The marketing name, such as "MacBook Air (13-inch, M4, 2025)".
    var modelName: String?
    var chip: String?
    var memory: String?
    var osVersion: String?
    var cpuCores: Int?
    /// Slowest group first. Empty when the CPU has only one kind of core.
    var coreGroups: [CoreGroup] = []
    var gpuCores: Int?
    var neuralEngineCores: Int?

    /// The core groups in short form, such as "6E/4P", or nil when there is only one kind of core.
    /// Uses the first letter of the names macOS reports, because they differ between chips.
    var coreGroupSummary: String? {
        coreGroups.isEmpty ? nil : coreGroups.map { "\($0.count)\($0.name.prefix(1))" }.joined(separator: "/")
    }
}
