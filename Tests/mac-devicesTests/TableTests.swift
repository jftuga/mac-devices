// Tests the text output: columns, the list used in narrow windows, the description of the Mac, color and unsafe text.
import Foundation
import Testing
@testable import mac_devices

struct TableTests {
    private let mac = SystemInfo(hostname: "studio", modelName: "Mac Studio", chip: "Apple M4", memory: 34_359_738_368, osVersion: "26.7.3", cpuCores: 10, coreGroups: [CoreGroup(name: "Efficiency", count: 6), CoreGroup(name: "Performance", count: 4)], gpuCores: 8)

    private func render(_ devices: [Device], categories: Set<DeviceCategory>, failures: [DeviceCategory: String] = [:], system: SystemInfo? = nil, width: Int? = nil, usesColor: Bool = false) -> String {
        TableRenderer(categories: categories, failures: failures, system: system, terminal: Terminal(width: width, usesColor: usesColor)).render(devices)
    }

    @Test func requestedCategoriesOnlyAreShown() {
        let text = render([makeDevice(.camera, name: "Cam")], categories: [.usb, .thunderbolt, .camera])
        #expect(text == "1 device: 1 physical, 0 virtual\n\nCameras (1)\n  NAME  ID\n  Cam   id\n\nNone found: USB, Thunderbolt")
    }

    @Test func unreadableCategoriesAreNotCalledEmpty() {
        #expect(render([], categories: [.usb], failures: [.usb: "denied", .disk: "denied"]) == "Could not be read: USB")
    }

    @Test func detailsBecomeColumnsWithUnitsAndStatuses() {
        let devices = [
            makeDevice(.microphone, name: "A", isVirtual: true, details: ["channels": .integer(2), "sampleRateHz": .number(44100), "default": .flag(true)]),
            makeDevice(.microphone, name: "B", details: ["channels": .integer(1), "default": .flag(false)])
        ]
        let expected = """
            Microphones (2)
              NAME  STATUS            CHANNELS  SAMPLE RATE  ID
              A     Virtual, Default  2         44.1 kHz     id
              B     -                 1         -            id
            """
        #expect(render(devices, categories: [.microphone]) == expected)
    }

    @Test func detailsKeepTheirOrderAndUnknownOnesComeLast() {
        let device = makeDevice(.usb, name: "A", details: ["aNewKey": .text("x"), "serial": .text("S1"), "linkMbps": .number(480), "hub": .flag(false)])
        #expect(render([device], categories: [.usb]) == "USB (1)\n  NAME  LINK SPEED  HUB  SERIAL  ANEWKEY  ID\n  A     480 Mbps    no   S1      x        id")
    }

    @Test(arguments: [("linkUp", true, "Link up"), ("linkUp", false, "Link down"), ("connected", true, "Connected"), ("connected", false, "Not connected"), ("main", true, "Main display"), ("main", false, nil)] as [(String, Bool, String?)])
    func flagsAreWordedAsStatuses(key: String, isOn: Bool, expected: String?) {
        #expect(DeviceText.statuses(of: makeDevice(.network, details: [key: .flag(isOn)])).map(\.label) == [expected].compactMap { $0 })
    }

    @Test(arguments: [(DeviceCategory.bluetooth, false), (.network, true)])
    func transportIsLeftOutOnlyForBluetooth(category: DeviceCategory, isShown: Bool) {
        let device = Device(category: category, name: "A", manufacturer: nil, identifier: "id", transport: "Bluetooth", isVirtual: false, details: [:])
        #expect(render([device], categories: [category]).contains("TRANSPORT") == isShown)
    }

    @Test func tableTooWideForTheWindowBecomesAList() {
        let devices = [makeDevice(.camera, name: "A", details: ["model": .text("M1")]), makeDevice(.camera, name: "B")]
        let table = render(devices, categories: [.camera], width: 17)
        #expect(table == "Cameras (2)\n  NAME  MODEL  ID\n  A     M1     id\n  B     -      id")
        let list = render(devices, categories: [.camera], width: 16)
        #expect(list == "Cameras (2)\n  A\n    Model  M1\n    ID     id\n  B\n    ID     id")
    }

    @Test func macIsDescribedInTwoColumnsWhenTheyFit() {
        let wide = """
            studio
            Mac Studio                10 CPU cores (6E/4P)
            Apple M4, 32 GB memory     8 GPU cores
            macOS 26.7.3
            """
        #expect(render([], categories: [], system: mac) == wide)
        #expect(render([], categories: [], system: mac, width: 46) == wide)
        #expect(render([], categories: [], system: mac, width: 45) == "studio\nMac Studio\nApple M4, 32 GB memory\nmacOS 26.7.3\n10 CPU cores (6E/4P)\n 8 GPU cores")
    }

    @Test func colorDoesNotChangeTheLayout() {
        let devices = [makeDevice(.disk, name: "A", isVirtual: true, details: ["size": .bytes(1000)]), makeDevice(.disk, name: "Longer")]
        for width in [nil, 20] {
            let colored = render(devices, categories: [.disk], system: mac, width: width, usesColor: true)
            #expect(colored.contains("\u{1B}[33mVirtual\u{1B}[0m"))
            #expect(colored.contains("\u{1B}[2m\(width == nil ? "SIZE" : "Size")\u{1B}[0m"))
            let plain = ["0", "1", "2", "33"].reduce(colored) { $0.replacing("\u{1B}[\($1)m", with: "") }
            #expect(plain == render(devices, categories: [.disk], system: mac, width: width))
        }
    }

    @Test(arguments: [(["TERM": "xterm-256color"], true), (["TERM": "xterm", "NO_COLOR": ""], true), (["TERM": "xterm", "NO_COLOR": "1"], false), (["TERM": "dumb"], false), ([:], false)] as [([String: String], Bool)])
    func colorFollowsTheEnvironment(environment: [String: String], expected: Bool) {
        #expect(Terminal.allowsColor(environment) == expected)
    }

    @Test func wideCharactersAreAligned() {
        let table = render([makeDevice(.volume, name: "日本語🎧"), makeDevice(.volume, name: "12345678")], categories: [.volume])
        // Four characters that each take two columns need the same padding as eight narrow ones.
        #expect(table.hasSuffix("  日本語🎧  id\n  12345678  id"))
    }

    @Test(arguments: [nil, 10])
    func hostileTextIsNeutralized(width: Int?) {
        let hostile = "a\u{1B}[31m\nFAKE\u{202E}\u{2028}b"
        let device = Device(category: .volume, name: hostile, manufacturer: hostile, identifier: hostile, transport: hostile, isVirtual: false, details: ["disk": .text(hostile)])
        let text = render([device], categories: [.volume], system: SystemInfo(hostname: hostile, modelName: hostile, chip: hostile), width: width)
        #expect(!text.contains("\u{1B}"))
        #expect(!text.contains("\nFAKE"))
        // Name, manufacturer, identifier, transport, detail, hostname, model and chip.
        #expect(text.components(separatedBy: "a\u{FFFD}[31m\u{FFFD}FAKE\u{FFFD}\u{FFFD}b").count - 1 == 8)
    }
}
