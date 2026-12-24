// Parses the command-line arguments into the options main needs.
// Device names in --only and --exclude ignore case, and "audio outputs" may be written with a space or a hyphen.

/// An invalid command line.
struct UsageError: Error, CustomStringConvertible {
    let description: String
}

/// How the devices are printed.
enum OutputFormat {
    case table
    case json
    case html
}

/// The choices made on the command line.
struct Options {
    private(set) var showsHelp = false
    private(set) var showsVersion = false
    private(set) var format = OutputFormat.table
    /// The categories to report. All of them unless --only or --exclude is given.
    private(set) var categories = Set(DeviceCategory.allCases)
    /// Limits output to virtual devices when true and physical devices when false. Nil shows both.
    private(set) var isVirtual: Bool?

    static let usage = """
        Usage: \(PGM_NAME) [--json | --html] [--only LIST | --exclude LIST] [--virtual | --physical]

        List physical and virtual devices.

        Options:
          --json          Print a JSON array instead of tables
          --html          Print a standalone web page instead of tables
          --only LIST     Show only these devices, separated by commas
          --exclude LIST  Show all devices except these, separated by commas
          --virtual       Show only virtual devices
          --physical      Show only physical devices
          --version       Show the version
          -h, --help      Show this help

        Devices: \(deviceNames)

        In scripts, prefer --only. Device types added in later versions will appear
        in --exclude output.

        Examples:
          \(PGM_NAME) --only cameras,microphones,usb
          \(PGM_NAME) --virtual --exclude volumes
          \(PGM_NAME) --html > devices.html
        """

    static let version = "\(PGM_NAME) v\(PGM_VERSION)\n\(PGM_URL)"

    private static let deviceNames = DeviceCategory.allCases.map(\.rawValue).joined(separator: ", ")

    /// Parses arguments, not including the program name. A help or version flag anywhere overrides the rest.
    init(arguments: [String]) throws {
        if arguments.contains("-h") || arguments.contains("--help") {
            showsHelp = true
            return
        }
        if arguments.contains("--version") {
            showsVersion = true
            return
        }
        var selected: Set<DeviceCategory> = []
        var excluded: Set<DeviceCategory> = []
        var remaining = arguments[...]
        while let argument = remaining.popFirst() {
            if argument == "--json" || argument == "--html" {
                let requested: OutputFormat = argument == "--json" ? .json : .html
                guard format == .table || format == requested else { throw UsageError(description: "--json and --html cannot be used together") }
                format = requested
            } else if argument == "--virtual" || argument == "--physical" {
                let wantsVirtual = argument == "--virtual"
                guard isVirtual == nil || isVirtual == wantsVirtual else { throw UsageError(description: "--virtual and --physical cannot be used together") }
                isVirtual = wantsVirtual
            } else if let list = try Self.value(of: "--only", in: argument, remaining: &remaining) {
                selected.formUnion(try Self.parseCategories(list, flag: "--only"))
            } else if let list = try Self.value(of: "--exclude", in: argument, remaining: &remaining) {
                excluded.formUnion(try Self.parseCategories(list, flag: "--exclude"))
            } else {
                throw UsageError(description: "unknown argument: \(argument)")
            }
        }
        guard selected.isEmpty || excluded.isEmpty else { throw UsageError(description: "--only and --exclude cannot be used together") }
        if !selected.isEmpty { categories = selected }
        categories.subtract(excluded)
        guard !categories.isEmpty else { throw UsageError(description: "--exclude leaves no devices to show") }
    }

    /// Reports whether any of the categories could contain a device that passes the filters.
    func needs(_ candidates: Set<DeviceCategory>) -> Bool {
        candidates.contains { categories.contains($0) && (isVirtual != true || $0.canBeVirtual) }
    }

    /// Reports whether a device passes every filter.
    func includes(_ device: Device) -> Bool {
        categories.contains(device.category) && (isVirtual == nil || isVirtual == device.isVirtual)
    }

    /// Returns a flag's list, written as "--flag LIST" or "--flag=LIST", or nil when the argument is not that flag.
    private static func value(of flag: String, in argument: String, remaining: inout ArraySlice<String>) throws -> String? {
        if argument.hasPrefix(flag + "=") { return String(argument.dropFirst(flag.count + 1)) }
        guard argument == flag else { return nil }
        guard let list = remaining.popFirst() else { throw UsageError(description: "\(flag) needs a list of devices") }
        return list
    }

    private static func parseCategories(_ list: String, flag: String) throws -> [DeviceCategory] {
        try list.split(separator: ",", omittingEmptySubsequences: false).map { item in
            guard let text = String(item).nonBlank else { throw UsageError(description: "\(flag) has an empty device name") }
            let name = text.lowercased().split(separator: " ").joined(separator: "-")
            guard let category = DeviceCategory.allCases.first(where: { $0.rawValue == name }) else { throw UsageError(description: "unknown device: \(text)\nDevices: \(deviceNames)") }
            return category
        }
    }
}
