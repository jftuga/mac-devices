// Cleans up and measures text that comes from devices, which may be blank, padded or hostile.
// Volume, USB and Bluetooth names are chosen by whoever made or named the device.
import Foundation

/// The locale used to measure text. The shell may use the C locale, where wide characters cannot be measured.
/// It is never changed or freed, so sharing it between threads is safe.
private nonisolated(unsafe) let measuringLocale = newlocale(LC_CTYPE_MASK, "en_US.UTF-8", nil)

extension String {
    /// The text without surrounding whitespace, or nil when nothing is left.
    var nonBlank: String? {
        let text = trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    /// The text as a manufacturer name, or nil when it is blank or a placeholder macOS uses for a missing name.
    var manufacturerName: String? {
        guard let name = nonBlank, !["unknown", "unknown manufacturer"].contains(name.lowercased()) else { return nil }
        return name
    }

    /// The text with characters that could move the cursor, break a line or reorder text replaced.
    var terminalSafe: String {
        String(String.UnicodeScalarView(unicodeScalars.map { $0.isUnsafeInTerminal ? "\u{FFFD}" : $0 }))
    }

    /// The text ready to place in HTML content or a quoted attribute, also without characters that could reorder it.
    /// Works on scalars because a combining mark after "<" would hide it from a comparison of whole characters.
    var htmlSafe: String {
        terminalSafe.unicodeScalars.reduce(into: "") { result, scalar in
            switch scalar {
            case "&": result += "&amp;"
            case "<": result += "&lt;"
            case ">": result += "&gt;"
            case "\"": result += "&quot;"
            case "'": result += "&#39;"
            default: result.unicodeScalars.append(scalar)
            }
        }
    }

    /// Terminal columns the text occupies. Most East Asian characters and emoji take two.
    var terminalWidth: Int {
        // Set only for this thread, because changing the locale of the whole process can crash other threads that use it.
        let previousLocale = uselocale(measuringLocale)
        defer { uselocale(previousLocale) }
        return reduce(0) { total, character in total + (character.unicodeScalars.map { max(0, Int(wcwidth(wchar_t($0.value)))) }.max() ?? 0) }
    }
}

private extension Unicode.Scalar {
    var isUnsafeInTerminal: Bool {
        switch properties.generalCategory {
        case .control, .lineSeparator, .paragraphSeparator: true
        default: properties.isBidiControl
        }
    }
}
