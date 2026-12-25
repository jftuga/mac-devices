// Parses the command-line arguments into the options main needs.
// Names in --only and --exclude ignore case, and "audio outputs" may be written with a space or a hyphen.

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
    /// Whether to describe the Mac itself. This follows --only and --exclude, but not --virtual and --physical.
    private(set) var includesSystem = true
    /// Limits output to virtual devices when true and physical devices when false. Nil shows both.
    private(set) var isVirtual: Bool?

    static let usage = """
        Usage: \(PGM_NAME) [--json | --html] [--only LIST | --exclude LIST] [--virtual | --physical]

        Describe this Mac and list its physical and virtual devices.

        Options:
          -j, --json          Save JSON to a file instead of printing tables
          -H, --html          Save a web page to a file instead of printing tables
          -o, --only LIST     Show only these, separated by commas
          -e, --exclude LIST  Show everything except these, separated by commas
          -v, --virtual       Show only virtual devices
          -p, --physical      Show only physical devices
          -V, --version       Show the version
          -h, --help          Show this help

        LIST can contain: \(names.joined(separator: ", "))

        "system" is the Mac itself: its name, model, chip, memory, macOS version and
        core counts. --virtual and --physical do not affect it.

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

    /// The name that stands for the Mac itself in --only and --exclude.
    private static let systemName = "system"
    /// Everything --only and --exclude accept.
    private static let names = [systemName] + DeviceCategory.allCases.map(\.rawValue)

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
        var selected: Set<String> = []
        var excluded: Set<String> = []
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
                selected.formUnion(try Self.parseNames(list, flag: "--only"))
            } else if let list = try Self.value(of: "--exclude", in: argument, remaining: &remaining) {
                excluded.formUnion(try Self.parseNames(list, flag: "--exclude"))
            } else {
                throw UsageError(description: "unknown argument: \(original)")
            }
        }
        guard selected.isEmpty || excluded.isEmpty else { throw UsageError(description: "--only and --exclude cannot be used together") }
        let shown = selected.isEmpty ? Set(Self.names).subtracting(excluded) : selected
        guard !shown.isEmpty else { throw UsageError(description: "--exclude leaves nothing to show") }
        categories = categories.filter { shown.contains($0.rawValue) }
        includesSystem = shown.contains(Self.systemName)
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
        guard let list = remaining.popFirst() else { throw UsageError(description: "\(flag) needs a list of names") }
        return list
    }

    private static func parseNames(_ list: String, flag: String) throws -> [String] {
        try list.split(separator: ",", omittingEmptySubsequences: false).map { item in
            guard let text = String(item).nonBlank else { throw UsageError(description: "\(flag) has an empty name") }
            let name = text.lowercased().split(separator: " ").joined(separator: "-")
            guard names.contains(name) else { throw UsageError(description: "unknown name: \(text)\nNames: \(names.joined(separator: ", "))") }
            return name
        }
    }
}
