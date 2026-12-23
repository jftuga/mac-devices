// Lists cameras through AVFoundation, including Continuity and virtual cameras.
// Enumeration does not open a camera, so it needs no camera permission.
import AVFoundation

/// Collects physical and virtual cameras.
struct CameraCollector: DeviceCollector {
    let label = "cameras"
    let categories: Set<DeviceCategory> = [.camera]

    func collect() -> [Device] {
        let types: [AVCaptureDevice.DeviceType] = [.builtInWideAngleCamera, .external, .continuityCamera, .deskViewCamera]
        // No media type filter, because DV-style cameras deliver muxed audio and video.
        let session = AVCaptureDevice.DiscoverySession(deviceTypes: types, mediaType: nil, position: .unspecified)
        // macOS does not mark an iPhone's Desk View camera as a Continuity camera, so it is found through its companion.
        let continuityCameras = session.devices.filter(\.isContinuityCamera)
        let continuityIDs = Set((continuityCameras + continuityCameras.compactMap(\.companionDeskViewCamera)).map(\.uniqueID))
        return session.devices.map { makeDevice(from: $0, isContinuity: continuityIDs.contains($0.uniqueID)) }
    }

    private func makeDevice(from camera: AVCaptureDevice, isContinuity: Bool) -> Device {
        let transport = TransportType(code: UInt32(bitPattern: camera.transportType))
        return Device(
            category: .camera,
            name: camera.localizedName.nonBlank ?? camera.uniqueID,
            manufacturer: camera.manufacturer.manufacturerName,
            identifier: camera.uniqueID,
            // iPhone cameras report their transport only as "Other".
            transport: isContinuity ? "Continuity" : transport.name,
            isVirtual: transport.isVirtual,
            details: ["model": .text(camera.modelID)]
        )
    }
}
