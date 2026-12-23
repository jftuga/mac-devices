// Lists microphones and audio outputs through CoreAudio, including virtual and aggregate devices.
// A device with both input and output channels is reported once in each category.
import CoreAudio
import Foundation

/// Collects physical and virtual audio devices.
struct AudioCollector: DeviceCollector {
    let label = "audio"
    let categories: Set<DeviceCategory> = [.microphone, .audioOutput]

    func collect() throws -> [Device] {
        let system = AudioObjectID(kAudioObjectSystemObject)
        let deviceIDs: [AudioObjectID] = try readArray(system, kAudioHardwarePropertyDevices, filler: 0)
        let defaultInput: AudioObjectID? = readValue(system, kAudioHardwarePropertyDefaultInputDevice, initial: 0)
        let defaultOutput: AudioObjectID? = readValue(system, kAudioHardwarePropertyDefaultOutputDevice, initial: 0)
        let inputs = deviceIDs.compactMap { makeDevice($0, category: .microphone, scope: kAudioObjectPropertyScopeInput, defaultID: defaultInput) }
        let outputs = deviceIDs.compactMap { makeDevice($0, category: .audioOutput, scope: kAudioObjectPropertyScopeOutput, defaultID: defaultOutput) }
        return inputs + outputs
    }

    /// Builds a device for one direction, or returns nil when it has no channels in that direction.
    private func makeDevice(_ id: AudioObjectID, category: DeviceCategory, scope: AudioObjectPropertyScope, defaultID: AudioObjectID?) -> Device? {
        let channels = channelCount(id, scope: scope)
        guard channels > 0 else { return nil }
        let transport = TransportType(code: readValue(id, kAudioDevicePropertyTransportType, initial: 0) ?? 0)
        var details: [String: DetailValue] = ["channels": .integer(channels), "default": .flag(id == defaultID)]
        if let sampleRate: Float64 = readValue(id, kAudioDevicePropertyNominalSampleRate, initial: 0) {
            details["sampleRateHz"] = .number(sampleRate)
        }
        return Device(
            category: category,
            name: readString(id, kAudioObjectPropertyName)?.nonBlank ?? "Audio device \(id)",
            // For Bluetooth devices, macOS reports Apple as the manufacturer whoever made them.
            manufacturer: transport.isBluetooth ? nil : readString(id, kAudioObjectPropertyManufacturer)?.manufacturerName,
            identifier: readString(id, kAudioDevicePropertyDeviceUID) ?? String(id),
            transport: transport.name,
            isVirtual: transport.isVirtual,
            details: details
        )
    }

    /// Adds up the channels of every stream in one direction.
    private func channelCount(_ id: AudioObjectID, scope: AudioObjectPropertyScope) -> Int {
        var address = propertyAddress(kAudioDevicePropertyStreamConfiguration, scope: scope)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr, size > 0 else { return 0 }
        let buffer = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { buffer.deallocate() }
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, buffer) == noErr else { return 0 }
        let bufferList = UnsafeMutableAudioBufferListPointer(buffer.assumingMemoryBound(to: AudioBufferList.self))
        return bufferList.reduce(0) { $0 + Int($1.mNumberChannels) }
    }

    private func propertyAddress(_ selector: AudioObjectPropertySelector, scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    private func readArray<Element: BitwiseCopyable>(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector, filler: Element) throws -> [Element] {
        var address = propertyAddress(selector)
        var size: UInt32 = 0
        var status = AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size)
        guard status == noErr else { throw CollectorError.systemCall(operation: "AudioObjectGetPropertyDataSize", status: status) }
        var values = [Element](repeating: filler, count: Int(size) / MemoryLayout<Element>.stride)
        status = AudioObjectGetPropertyData(id, &address, 0, nil, &size, &values)
        guard status == noErr else { throw CollectorError.systemCall(operation: "AudioObjectGetPropertyData", status: status) }
        return Array(values.prefix(Int(size) / MemoryLayout<Element>.stride))
    }

    private func readValue<Value: BitwiseCopyable>(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector, initial: Value) -> Value? {
        var address = propertyAddress(selector)
        var value = initial
        var size = UInt32(MemoryLayout<Value>.size)
        return AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr ? value : nil
    }

    private func readString(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector) -> String? {
        var address = propertyAddress(selector)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value?.takeRetainedValue() as String?
    }
}
