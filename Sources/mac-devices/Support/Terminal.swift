// Describes where printed output goes, so tables can fit the window and use color only where it will be shown.
// Output sent to a pipe or file has no width limit and no color, which keeps it the same everywhere.
import Foundation

/// The width and color support of standard output.
struct Terminal {
    /// Columns in the window, or nil when output is not going to a terminal.
    let width: Int?
    let usesColor: Bool

    /// The text styles used in output. The raw value is the ANSI code.
    enum Style: Int {
        case bold = 1
        case dim = 2
        case yellow = 33
    }

    static func standardOutput() -> Terminal {
        guard isatty(STDOUT_FILENO) == 1 else { return Terminal(width: nil, usesColor: false) }
        var size = winsize()
        let hasSize = ioctl(STDOUT_FILENO, TIOCGWINSZ, &size) == 0 && size.ws_col > 0
        return Terminal(width: hasSize ? Int(size.ws_col) : nil, usesColor: allowsColor(ProcessInfo.processInfo.environment))
    }

    /// Follows no-color.org, where any value except an empty one turns color off.
    static func allowsColor(_ environment: [String: String]) -> Bool {
        environment["NO_COLOR", default: ""].isEmpty && !["", "dumb"].contains(environment["TERM", default: ""])
    }

    func styled(_ text: String, _ style: Style) -> String {
        usesColor ? "\u{1B}[\(style.rawValue)m\(text)\u{1B}[0m" : text
    }
}
