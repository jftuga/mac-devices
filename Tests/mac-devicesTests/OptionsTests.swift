// Tests command-line parsing: device lists, filters, flag precedence and rejected input.
import Testing
@testable import mac_devices

struct OptionsTests {
    private let everyCategory = Set(DeviceCategory.allCases)

    @Test func defaultsShowEverythingAsTables() throws {
        let options = try Options(arguments: [])
        #expect(options.categories == everyCategory)
        #expect(options.isVirtual == nil)
        #expect(options.format == .table)
    }

    @Test(arguments: DeviceCategory.allCases)
    func everyCategoryCanBeSelected(category: DeviceCategory) throws {
        #expect(try Options(arguments: ["--only", category.rawValue]).categories == [category])
    }

    @Test(arguments: [["--only", "USB, Audio Outputs"], ["--only=usb,audio-outputs"], ["--only", "usb", "--only", "audio-outputs"]])
    func onlyAcceptsEverySpelling(arguments: [String]) throws {
        #expect(try Options(arguments: arguments).categories == [.usb, .audioOutput])
    }

    @Test(arguments: [["--exclude", "bluetooth,disks"], ["--exclude=Bluetooth", "--exclude", "disks"]])
    func excludeKeepsEverythingElse(arguments: [String]) throws {
        #expect(try Options(arguments: arguments).categories == everyCategory.subtracting([.bluetooth, .disk]))
    }

    @Test func filtersCombine() throws {
        let options = try Options(arguments: ["--json", "--virtual", "--only", "disks"])
        #expect(options.format == .json)
        #expect(options.includes(makeDevice(.disk, isVirtual: true)))
        #expect(!options.includes(makeDevice(.disk, isVirtual: false)))
        #expect(!options.includes(makeDevice(.volume, isVirtual: true)))
    }

    @Test(arguments: [(["--json"], .json), (["--html"], .html), (["--html", "--html"], .html)] as [([String], OutputFormat)])
    func formatCanBeSelected(arguments: [String], expected: OutputFormat) throws {
        #expect(try Options(arguments: arguments).format == expected)
    }

    @Test func physicalLeavesOutVirtualDevices() throws {
        let options = try Options(arguments: ["--physical"])
        #expect(options.includes(makeDevice(.camera, isVirtual: false)))
        #expect(!options.includes(makeDevice(.camera, isVirtual: true)))
    }

    @Test func onlyNeededCategoriesAreRead() throws {
        #expect(try Options(arguments: []).needs([.bluetooth]))
        #expect(try Options(arguments: ["--physical"]).needs([.bluetooth]))
        #expect(try !Options(arguments: ["--virtual"]).needs([.bluetooth]))
        #expect(try Options(arguments: ["--only", "microphones"]).needs([.microphone, .audioOutput]))
        #expect(try !Options(arguments: ["--exclude", "disks"]).needs([.disk]))
    }

    @Test func helpAndVersionOverrideInvalidArguments() throws {
        #expect(try Options(arguments: ["--bogus", "--version"]).showsVersion)
        let options = try Options(arguments: ["--bogus", "--version", "--help"])
        #expect(options.showsHelp)
        #expect(!options.showsVersion)
    }

    @Test(arguments: [
        ["--bogus"], [""], ["cameras"], ["--excluded", "usb"],
        ["--only"], ["--only", ""], ["--only="], ["--only", "usb,"], ["--only", "webcams"], ["--only", "--json"],
        ["--exclude"], ["--exclude", "bluetoth"],
        ["--only", "usb", "--exclude", "disks"],
        ["--virtual", "--physical"],
        ["--json", "--html"], ["--html", "--json"],
        ["--exclude", DeviceCategory.allCases.map(\.rawValue).joined(separator: ",")]
    ])
    func rejectsInvalidArguments(arguments: [String]) {
        #expect(throws: UsageError.self) { try Options(arguments: arguments) }
    }
}
