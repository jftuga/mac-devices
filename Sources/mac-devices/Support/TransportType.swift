// Translates the four-character transport codes shared by CoreAudio and AVFoundation.
// Cameras and audio devices both use these codes to say how they are attached.
import CoreAudio
import Foundation
import IOKit.audio

/// How an audio device or camera is attached to the Mac.
struct TransportType {
    let code: UInt32

    /// Readable name, or nil when the driver reports no transport.
    var name: String? {
        switch code {
        case kAudioDeviceTransportTypeUnknown: nil
        case kAudioDeviceTransportTypeBuiltIn: "Built-in"
        case kAudioDeviceTransportTypeAggregate, kAudioDeviceTransportTypeAutoAggregate: "Aggregate"
        case kAudioDeviceTransportTypeVirtual: "Virtual"
        case kAudioDeviceTransportTypePCI: "PCI"
        case kAudioDeviceTransportTypeUSB: "USB"
        case kAudioDeviceTransportTypeFireWire: "FireWire"
        case kAudioDeviceTransportTypeBluetooth: "Bluetooth"
        case kAudioDeviceTransportTypeBluetoothLE: "Bluetooth LE"
        case kAudioDeviceTransportTypeHDMI: "HDMI"
        case kAudioDeviceTransportTypeDisplayPort: "DisplayPort"
        case kAudioDeviceTransportTypeAirPlay: "AirPlay"
        case kAudioDeviceTransportTypeAVB: "AVB"
        case kAudioDeviceTransportTypeThunderbolt: "Thunderbolt"
        // macOS can report the wired code for an iPhone that is not on a cable, so the two are not told apart.
        case kAudioDeviceTransportTypeContinuityCaptureWired, kAudioDeviceTransportTypeContinuityCaptureWireless: "Continuity"
        // Cameras can also use these codes, which only IOKit defines.
        case UInt32(kIOAudioDeviceTransportTypeNetwork): "Network"
        case UInt32(kIOAudioDeviceTransportTypeWireless): "Wireless"
        case UInt32(kIOAudioDeviceTransportTypeOther): "Other"
        default: fourCharacterCode
        }
    }

    /// True for software devices, including aggregates that combine other devices.
    var isVirtual: Bool {
        [kAudioDeviceTransportTypeVirtual, kAudioDeviceTransportTypeAggregate, kAudioDeviceTransportTypeAutoAggregate].contains(code)
    }

    /// True for devices connected over Bluetooth, including Bluetooth LE.
    var isBluetooth: Bool {
        [kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE].contains(code)
    }

    private var fourCharacterCode: String {
        let bytes = [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: code >> UInt32($0)) }
        return String(decoding: bytes, as: UTF8.self).trimmingCharacters(in: .whitespaces)
    }
}
