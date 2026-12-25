// Entry point for mac-devices: runs the collectors that are needed and prints the result.
// JSON and HTML are saved to a file in the current directory, and only the file's name is printed.
// If one collector fails, the others still run, a message goes to stderr and the exit status is 1.
import Foundation

/// The command-line program.
@main
struct MacDevices {
    static func main() {
        let options: Options
        do {
            options = try Options(arguments: Array(CommandLine.arguments.dropFirst()))
        } catch {
            writeError("\(error)\nRun \(PGM_NAME) --help for usage.")
            exit(EX_USAGE)
        }
        if options.showsHelp {
            print(Options.usage)
            return
        }
        if options.showsVersion {
            print(Options.version)
            return
        }
        let (devices, failures) = collect(options)
        let system = options.includesSystem ? SystemInfoCollector().collect() : nil
        let generatedAt = Date()
        do {
            switch options.format {
            case .table: print(TableRenderer(categories: options.categories, failures: failures, system: system, terminal: .standardOutput()).render(devices))
            case .json: try save(JSONRenderer(categories: options.categories, system: system).render(devices), fileExtension: "json", generatedAt: generatedAt)
            case .html: try save(HTMLRenderer(categories: options.categories, failures: failures, system: system, generatedAt: generatedAt).render(devices), fileExtension: "html", generatedAt: generatedAt)
            }
        } catch let error as EncodingError {
            writeError("could not encode JSON: \(error)")
            exit(EXIT_FAILURE)
        } catch {
            writeError("could not save the output: \(error.localizedDescription)")
            exit(EXIT_FAILURE)
        }
        if !failures.isEmpty { exit(EXIT_FAILURE) }
    }

    /// Runs the collectors needed for the requested devices. Returns the devices in display order, and why any categories could not be read.
    @MainActor
    private static func collect(_ options: Options) -> (devices: [Device], failures: [DeviceCategory: String]) {
        let collectors: [any DeviceCollector] = [CameraCollector(), AudioCollector(), DisplayCollector(), DiskCollector(), VolumeCollector(), USBCollector(), ThunderboltCollector(), BluetoothCollector(), NetworkCollector()]
        var devices: [Device] = []
        var failures: [DeviceCategory: String] = [:]
        for collector in collectors where options.needs(collector.categories) {
            do {
                devices += try collector.collect().filter(options.includes)
            } catch {
                writeError("could not read \(collector.label): \(error)")
                for category in collector.categories { failures[category] = "\(error)" }
            }
        }
        return (DeviceOrder.sorted(devices), failures)
    }

    /// Saves the text in the current directory and prints the file's name, so scripts can use it.
    private static func save(_ text: String, fileExtension: String, generatedAt: Date) throws {
        let file = OutputFile(fileExtension: fileExtension, generatedAt: generatedAt)
        try file.save(text)
        print(file.name)
    }

    private static func writeError(_ message: String) {
        FileHandle.standardError.write(Data("\(PGM_NAME): \(message)\n".utf8))
    }
}
