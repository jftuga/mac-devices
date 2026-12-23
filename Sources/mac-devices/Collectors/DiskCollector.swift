// Lists whole disks and disk images, without their partitions.
// It does not read mounted volumes, so an unresponsive network share cannot block it.

/// Collects physical disks and disk images.
struct DiskCollector: DeviceCollector {
    let label = "disks"
    let categories: Set<DeviceCategory> = [.disk]

    func collect() throws -> [Device] {
        try DiskCatalog().disks
    }
}
