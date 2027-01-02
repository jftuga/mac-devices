// Describes the Mac itself, as opposed to the devices attached to it.
// Values that macOS does not report are nil and are left out of every output format.
import Foundation

/// A group of identical CPU cores, such as the efficiency cores.
struct CoreGroup: Encodable {
    /// The name macOS gives the group, such as "Performance".
    let name: String
    let count: Int
}

/// The identity and compute hardware of the Mac. The property names are the keys used in JSON.
struct SystemInfo: Encodable {
    var hostname: String?
    /// The marketing name, such as "MacBook Air (13-inch, M4, 2025)".
    var modelName: String?
    var chip: String?
    /// Installed memory in bytes.
    var memory: Int?
    /// The version number alone, such as "26.7.3".
    var osVersion: String?
    var cpuCores: Int?
    /// Slowest group first. Empty when the CPU has only one kind of core.
    var coreGroups: [CoreGroup] = []
    var gpuCores: Int?
    var neuralEngineCores: Int?

    /// The memory in words, such as "32 GB memory".
    var memoryText: String? {
        memory.map { "\(ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .memory)) memory" }
    }

    /// The system name and version, such as "macOS 26.7.3".
    var osText: String? {
        osVersion.map { "macOS \($0)" }
    }

    /// The core counts macOS reports, each with its label, such as 10 and "CPU cores (6E/4P)".
    var coreCounts: [(count: Int, label: String)] {
        let groups = coreGroupSummary.map { " (\($0))" } ?? ""
        return [(cpuCores, "CPU cores\(groups)"), (gpuCores, "GPU cores"), (neuralEngineCores, "Neural Engine cores")].compactMap { count, label in count.map { ($0, label) } }
    }

    /// The core groups in short form, such as "6E/4P", or nil when there is only one kind of core.
    /// Uses the first letter of the names macOS reports, because they differ between chips.
    private var coreGroupSummary: String? {
        coreGroups.isEmpty ? nil : coreGroups.map { "\($0.count)\($0.name.prefix(1))" }.joined(separator: "/")
    }
}
