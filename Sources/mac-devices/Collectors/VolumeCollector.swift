// Lists user-visible mounted volumes, including network volumes.
// Hidden system volumes are left out, and volumes stored on disk images are marked virtual.
import Foundation

/// Collects mounted volumes.
struct VolumeCollector: DeviceCollector {
    let label = "volumes"
    let categories: Set<DeviceCategory> = [.volume]

    private let keys: Set<URLResourceKey> = [.volumeNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityKey, .volumeIsLocalKey, .volumeIsReadOnlyKey]

    func collect() throws -> [Device] {
        let catalog = try DiskCatalog()
        guard let urls = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: Array(keys), options: .skipHiddenVolumes) else { throw CollectorError.unavailable(operation: "mountedVolumeURLs") }
        return urls.map { makeDevice(mountedAt: $0, catalog: catalog) }
    }

    /// Removes the password from a network address such as //user:password@server/share, and keeps the user name.
    /// Other mount sources, such as /dev/disk3s1, are returned unchanged.
    static func removingPassword(from source: String) -> String {
        guard let start = source.range(of: "//")?.upperBound else { return source }
        let server = source[start...].prefix { $0 != "/" }
        guard let at = server.lastIndex(of: "@"), let colon = server[..<at].firstIndex(of: ":") else { return source }
        return String(source[..<colon] + source[at...])
    }

    private func makeDevice(mountedAt url: URL, catalog: DiskCatalog) -> Device {
        // An unreachable network volume can fail either call. It is still listed with what is known.
        let values = (try? url.resourceValues(forKeys: keys)) ?? URLResourceValues()
        let mount = mountInfo(url.path)
        let backingDisk = mount.flatMap { catalog.backingDisk(forDevicePath: $0.source) }
        var details: [String: DetailValue] = ["mountPoint": .text(url.path)]
        if let mount { details["fileSystem"] = .text(mount.fileSystem) }
        if let total = values.volumeTotalCapacity { details["size"] = .bytes(total) }
        if let available = values.volumeAvailableCapacity { details["available"] = .bytes(available) }
        if let isReadOnly = values.volumeIsReadOnly { details["readOnly"] = .flag(isReadOnly) }
        if let backingDisk { details["disk"] = .text(backingDisk.identifier) }
        return Device(
            category: .volume,
            name: values.volumeName?.nonBlank ?? url.lastPathComponent,
            manufacturer: nil,
            identifier: mount.map { Self.removingPassword(from: $0.source) } ?? url.path,
            transport: values.volumeIsLocal == false ? "Network" : backingDisk?.transport,
            isVirtual: backingDisk?.isVirtual ?? false,
            details: details
        )
    }

    private func mountInfo(_ path: String) -> (source: String, fileSystem: String)? {
        var info = statfs()
        guard statfs(path, &info) == 0 else { return nil }
        return (string(fromCharacters: info.f_mntfromname), string(fromCharacters: info.f_fstypename))
    }

    /// Converts a fixed-size C character array, imported as a tuple, to a string.
    private func string<Characters>(fromCharacters characters: Characters) -> String {
        withUnsafeBytes(of: characters) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }
}
