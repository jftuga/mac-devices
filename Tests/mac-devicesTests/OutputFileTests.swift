// Tests saved output: the timestamped file name, the content, and that existing files are kept.
import Foundation
import Testing
@testable import mac_devices

struct OutputFileTests {
    // 2026-01-02 15:04:05 UTC
    private let date = Date(timeIntervalSince1970: 1_767_366_245)

    @Test(arguments: [("json", 0, "devices--260102.150405.json"), ("html", 0, "devices--260102.150405.html"), ("json", -18000, "devices--260102.100405.json")])
    func nameHasTimestampAndExtension(fileExtension: String, secondsFromGMT: Int, expected: String) throws {
        let timeZone = try #require(TimeZone(secondsFromGMT: secondsFromGMT))
        #expect(OutputFile(fileExtension: fileExtension, generatedAt: date, timeZone: timeZone).name == expected)
    }

    @Test func savesTextWithoutReplacingAnExistingFile() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = OutputFile(fileExtension: "json", generatedAt: date)
        try file.save("[]", in: directory.path)
        #expect { try file.save("other", in: directory.path) } throws: { ($0 as? CocoaError)?.code == .fileWriteFileExists }
        #expect(try String(contentsOf: directory.appending(path: file.name), encoding: .utf8) == "[]\n")
    }

    @Test func missingCurrentDirectoryIsExplained() {
        #expect { try OutputFile(fileExtension: "json", generatedAt: date).save("[]", in: "") } throws: { $0.localizedDescription == "the path of the current directory is not available" }
    }
}
