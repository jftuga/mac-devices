// Parses the command-line arguments into the options main needs.
// Device names in --only and --exclude ignore case, and "audio outputs" may be written with a space or a hyphen.

/// An invalid command line.
struct UsageError: Error, CustomStringConvertible {
    let description: String
}

/// How the devices are reported. Tables are printed, and the other formats are saved to a file.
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
          -j, --json          Save a JSON array to a file instead of printing tables
          -H, --html          Save a web page to a file instead of printing tables
          -o, --only LIST     Show only these devices, separated by commas
          -e, --exclude LIST  Show all devices except these, separated by commas
          -v, --virtual       Show only virtual devices
          -p, --physical      Show only physical devices
          -V, --version       Show the version
          -h, --help          Show this help

        Devices: \(deviceNames)

        --json and --html save to devices--YYMMDD.hhmmss.json or .html in the current
        directory and print the file's name.

        In scripts, prefer --only. Device types added in later versions will appear
        in --exclude output.

        Examples:
          \(PGM_NAME) --only cameras,microphones,usb
          \(PGM_NAME) --virtual --exclude volumes
          open "$(\(PGM_NAME) --html)"
        """

    static let version = "\(PGM_NAME) v\(PGM_VERSION)\n\(PGM_URL)"

    /// The long form of each short flag.
    static let longFlags = [
        "-j": "--json",
        "-H": "--html",
        "-o": "--only",
        "-e": "--exclude",
        "-v": "--virtual",
        "-p": "--physical",
        "-V": "--version",
        "-h": "--help"
    ]

    private static let deviceNames = DeviceCategory.allCases.map(\.rawValue).joined(separator: ", ")

    /// Parses arguments, not including the program name. A help or version flag anywhere overrides the rest.
    init(arguments: [String]) throws {
        if arguments.contains(where: { Self.longForm(of: $0) == "--help" }) {
            showsHelp = true
            return
        }
        if arguments.contains(where: { Self.longForm(of: $0) == "--version" }) {
            showsVersion = true
            return
        }
        var selected: Set<DeviceCategory> = []
        var excluded: Set<DeviceCategory> = []
        var remaining = arguments[...]
        while let original = remaining.popFirst() {
            let argument = Self.longForm(of: original)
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
                throw UsageError(description: "unknown argument: \(original)")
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

    /// Replaces a short flag with its long form, keeping any "=LIST" after it. Other arguments are returned unchanged.
    private static func longForm(of argument: String) -> String {
        let flag = argument.prefix { $0 != "=" }
        guard let longFlag = longFlags[String(flag)] else { return argument }
        return longFlag + argument.dropFirst(flag.count)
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
