// Saves rendered output to a file named after the time it was generated, such as devices--261224.153045.json.
// An existing file is never replaced.
import Foundation

/// A timestamped file that holds JSON or HTML output.
struct OutputFile {
    let name: String

    /// Names the file devices--YYMMDD.hhmmss.EXTENSION, using a 24-hour clock.
    init(fileExtension: String, generatedAt: Date, timeZone: TimeZone = .current) {
        let formatter = DateFormatter()
        // A fixed locale keeps the digits and calendar the same whatever the user's region settings are.
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyMMdd.HHmmss"
        name = "devices--\(formatter.string(from: generatedAt)).\(fileExtension)"
    }

    /// Writes the text and a final newline to the file. Throws if the file already exists.
    func save(_ text: String, in directory: String = FileManager.default.currentDirectoryPath) throws {
        // The path is empty when the current directory was deleted or a folder above it cannot be read.
        guard !directory.isEmpty else { throw CocoaError(.fileNoSuchFile, userInfo: [NSLocalizedDescriptionKey: "the path of the current directory is not available"]) }
        try Data("\(text)\n".utf8).write(to: URL(filePath: directory, directoryHint: .isDirectory).appending(path: name), options: .withoutOverwriting)
    }
}
