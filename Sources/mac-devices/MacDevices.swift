// Entry point for mac-devices: runs the collectors that are needed and prints the result.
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
        do {
            switch options.format {
            case .table: print(TableRenderer(categories: options.categories).render(devices))
            case .json: print(try JSONRenderer().render(devices))
            case .html: print(HTMLRenderer(categories: options.categories, failures: failures, generatedAt: Date()).render(devices))
            }
        } catch {
            writeError("could not encode JSON: \(error)")
            exit(EXIT_FAILURE)
        }
        if !failures.isEmpty { exit(EXIT_FAILURE) }
    }

    /// Runs the collectors needed for the requested devices and returns why any categories could not be read.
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
        return (devices, failures)
    }

    private static func writeError(_ message: String) {
        FileHandle.standardError.write(Data("\(PGM_NAME): \(message)\n".utf8))
    }
}
