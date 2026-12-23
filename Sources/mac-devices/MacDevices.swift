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
        let (devices, succeeded) = collect(options)
        do {
            print(options.usesJSON ? try JSONRenderer().render(devices) : TableRenderer(categories: options.categories).render(devices))
        } catch {
            writeError("could not encode JSON: \(error)")
            exit(EXIT_FAILURE)
        }
        if !succeeded { exit(EXIT_FAILURE) }
    }

    /// Runs the collectors needed for the requested devices and reports whether all of them succeeded.
    @MainActor
    private static func collect(_ options: Options) -> (devices: [Device], succeeded: Bool) {
        let collectors: [any DeviceCollector] = [CameraCollector(), AudioCollector(), DisplayCollector(), DiskCollector(), VolumeCollector(), USBCollector(), ThunderboltCollector(), BluetoothCollector(), NetworkCollector()]
        var devices: [Device] = []
        var succeeded = true
        for collector in collectors where options.needs(collector.categories) {
            do {
                devices += try collector.collect().filter(options.includes)
            } catch {
                writeError("could not read \(collector.label): \(error)")
                succeeded = false
            }
        }
        return (devices, succeeded)
    }

    private static func writeError(_ message: String) {
        FileHandle.standardError.write(Data("\(PGM_NAME): \(message)\n".utf8))
    }
}
