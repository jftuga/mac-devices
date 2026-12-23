// swift-tools-version: 6.0
// Package definition for mac-devices, a CLI that lists physical and virtual devices.
// Info.plist is embedded in the binary because macOS reads camera and Bluetooth keys from it.
import PackageDescription

let package = Package(
    name: "mac-devices",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "mac-devices",
            linkerSettings: [
                .unsafeFlags(["-Xlinker", "-sectcreate", "-Xlinker", "__TEXT", "-Xlinker", "__info_plist", "-Xlinker", "\(Context.packageDirectory)/Support/Info.plist"])
            ]
        ),
        .testTarget(name: "mac-devicesTests", dependencies: ["mac-devices"])
    ]
)
