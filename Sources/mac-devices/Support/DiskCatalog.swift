// Finds whole disks and disk images through IOKit and DiskArbitration.
// The disk and volume collectors share it, and it never touches a mounted volume.
// Partitions and synthesized APFS disks are left out.
import DiskArbitration
import Foundation

/// A snapshot of the disks known to macOS.
struct DiskCatalog {
    /// Every whole disk and disk image.
    let disks: [Device]
    private let mediaByName: [String: IORegistryEntry]

    init() throws {
        guard let session = DASessionCreate(kCFAllocatorDefault) else { throw CollectorError.unavailable(operation: "DASessionCreate") }
        let media = try IORegistryEntry.services(ofClass: "IOMedia")
        disks = media.filter(Self.isBackingDisk).compactMap { Self.makeDisk($0, session: session) }
        mediaByName = Dictionary(media.compactMap { entry in entry.property("BSD Name", as: String.self).map { ($0, entry) } }, uniquingKeysWith: { first, _ in first })
    }

    /// Finds the disk or disk image that stores a volume, given a path such as /dev/disk3s1.
    func backingDisk(forDevicePath path: String) -> Device? {
        guard path.hasPrefix("/dev/") else { return nil }
        let volume = mediaByName[String(path.dropFirst("/dev/".count))]
        let backingDisk = volume?.lineage.first { $0.conforms(to: "IOMedia") && Self.isBackingDisk($0) }
        guard let name: String = backingDisk?.property("BSD Name") else { return nil }
        return disks.first { $0.identifier == name }
    }

    /// Reports whether a DiskArbitration protocol name is the one macOS gives disk images.
    static func isVirtual(protocolName: String) -> Bool {
        protocolName == "Virtual Interface"
    }

    /// Names how a disk is attached. Disk images get the name that virtual devices have in every other category.
    static func transportName(protocolName: String) -> String {
        isVirtual(protocolName: protocolName) ? "Virtual" : protocolName
    }

    /// True for a whole disk or disk image, and false for partitions and synthesized APFS disks.
    private static func isBackingDisk(_ entry: IORegistryEntry) -> Bool {
        entry.property("Whole") == true && !entry.conforms(to: "AppleAPFSMedia")
    }

    private static func makeDisk(_ entry: IORegistryEntry, session: DASession) -> Device? {
        guard let bsdName: String = entry.property("BSD Name"), let disk = DADiskCreateFromIOMedia(kCFAllocatorDefault, session, entry.object) else { return nil }
        let description = DADiskCopyDescription(disk) as? [CFString: Any] ?? [:]
        let protocolName = description[kDADiskDescriptionDeviceProtocolKey] as? String
        var details: [String: DetailValue] = [:]
        if let size = description[kDADiskDescriptionMediaSizeKey] as? Int { details["size"] = .bytes(size) }
        if let isInternal = description[kDADiskDescriptionDeviceInternalKey] as? Bool { details["internal"] = .flag(isInternal) }
        if let isRemovable = description[kDADiskDescriptionMediaRemovableKey] as? Bool { details["removable"] = .flag(isRemovable) }
        return Device(
            category: .disk,
            name: text(description[kDADiskDescriptionDeviceModelKey]) ?? text(description[kDADiskDescriptionMediaNameKey]) ?? bsdName,
            manufacturer: text(description[kDADiskDescriptionDeviceVendorKey])?.manufacturerName,
            identifier: bsdName,
            transport: protocolName.map(transportName),
            isVirtual: protocolName.map(isVirtual) ?? false,
            details: details
        )
    }

    private static func text(_ value: Any?) -> String? {
        (value as? String)?.nonBlank
    }
}
