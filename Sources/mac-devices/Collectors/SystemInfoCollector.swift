// Reads the Mac's name, model, chip, memory and core counts through sysctl, IOKit and SystemConfiguration.
// Nothing here is essential to listing devices, so a value that cannot be read is left out instead of reported as an error.
import Foundation
import SystemConfiguration

/// Collects details about the Mac itself.
struct SystemInfoCollector {
    func collect() -> SystemInfo {
        SystemInfo(
            // The name from Sharing settings. The name from gethostname can change with the network.
            hostname: (SCDynamicStoreCopyLocalHostName(nil) as String?)?.nonBlank,
            modelName: modelName(),
            chip: sysctlText("machdep.cpu.brand_string"),
            memory: ByteCountFormatter.string(fromByteCount: Int64(ProcessInfo.processInfo.physicalMemory), countStyle: .memory),
            osVersion: osVersion(),
            cpuCores: sysctlInteger("hw.physicalcpu"),
            coreGroups: coreGroups(),
            gpuCores: services("AGXAccelerator").compactMap { $0.property("gpu-core-count", as: Int.self) }.first,
            neuralEngineCores: neuralEngineCores()
        )
    }

    /// Reads the marketing name from the device tree, which only Apple silicon Macs have.
    private func modelName() -> String? {
        let name: Data? = IORegistryEntry.entry(atPath: "IODeviceTree:/product")?.property("product-name")
        return name.flatMap { text(fromNullTerminated: $0) }
    }

    private func osVersion() -> String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let patch = version.patchVersion > 0 ? ".\(version.patchVersion)" : ""
        return "macOS \(version.majorVersion).\(version.minorVersion)\(patch)"
    }

    /// Reads the kinds of CPU core. The kernel lists the fastest first, so the order is reversed.
    private func coreGroups() -> [CoreGroup] {
        guard let levelCount = sysctlInteger("hw.nperflevels"), levelCount > 1 else { return [] }
        let groups = (0..<levelCount).reversed().compactMap { level -> CoreGroup? in
            guard let name = sysctlText("hw.perflevel\(level).name"), let count = sysctlInteger("hw.perflevel\(level).physicalcpu") else { return nil }
            return CoreGroup(name: name, count: count)
        }
        // A partial list would not add up to the total.
        return groups.count == levelCount ? groups : []
    }

    /// Adds up the cores of every Neural Engine the driver reports, or returns nil when there are none.
    private func neuralEngineCores() -> Int? {
        let counts = services("H11ANEIn").compactMap { $0.property("DeviceProperties", as: [String: Any].self)?["ANEDevicePropertyNumANECores"] as? Int }
        return counts.isEmpty ? nil : counts.reduce(0, +)
    }

    private func services(_ className: String) -> [IORegistryEntry] {
        (try? IORegistryEntry.services(ofClass: className)) ?? []
    }

    private func sysctlInteger(_ name: String) -> Int? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return Int(value)
    }

    private func sysctlText(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var bytes = [UInt8](repeating: 0, count: size)
        guard sysctlbyname(name, &bytes, &size, nil, 0) == 0 else { return nil }
        return text(fromNullTerminated: bytes.prefix(size))
    }

    private func text(fromNullTerminated bytes: some Sequence<UInt8>) -> String? {
        String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self).nonBlank
    }
}
