# mac-devices

A macOS command-line tool that describes your Mac and lists its physical and virtual devices: cameras, microphones, audio outputs, displays, disks, mounted volumes, USB, Thunderbolt and paired Bluetooth devices, and network interfaces.

It reads macOS frameworks directly and has no third-party dependencies.

![Web page saved by mac-devices --html: a drawing of a Mac connected to each device type, above a searchable list of devices](docs/screenshot-light.png)

The web page saved by `mac-devices --html`. The hostname, user name and hardware IDs in this screenshot are fictitious, and only some device types are listed to keep it short.

## Install

```
brew install jftuga/tap/mac-devices
```

The released binary needs an Apple Silicon Mac. On an Intel Mac, build from source.

## Requirements

- macOS 14 or later
- Xcode with Swift 6 or later, to build from source

## Build

```
make            # optimized build: .build/release/mac-devices
make debug      # debug build: .build/debug/mac-devices
make run        # build, then list all devices
make html       # build, then write .build/release/devices--YYMMDD.hhmmss.html
make json       # build, then write .build/release/devices--YYMMDD.hhmmss.json
make test       # run the unit tests
make clean      # remove build output
make screenshot # recreate the image above, see docs/create_screenshot
```

## Usage

```
mac-devices [--json | --html] [--only LIST | --exclude LIST] [--virtual | --physical]
```

| Option | Effect |
|---|---|
| `-j`, `--json` | Save JSON to a file instead of printing tables |
| `-H`, `--html` | Save a standalone web page to a file instead of printing tables |
| `-o`, `--only LIST` | Show only these |
| `-e`, `--exclude LIST` | Show everything except these |
| `-v`, `--virtual` | Show only virtual devices |
| `-p`, `--physical` | Show only physical devices |
| `-V`, `--version` | Show the version |
| `-h`, `--help` | Show help |

`LIST` is separated by commas and ignores case. The names are `system`, `cameras`, `microphones`, `audio-outputs`, `displays`, `disks`, `volumes`, `usb`, `thunderbolt`, `bluetooth` and `network`.

`system` is the Mac itself: local hostname, model, chip, memory, macOS version, and the number of CPU, GPU and Neural Engine (ANE) cores. `6E/4P` means six efficiency and four performance cores. Anything macOS does not report is left out. `--virtual` and `--physical` do not affect it.

In scripts, prefer `--only`. Device types added in later versions will appear in `--exclude` output.

### Saved files

`--json` and `--html` save to `devices--YYMMDD.hhmmss.json` or `devices--YYMMDD.hhmmss.html` in the current directory, using the local date and 24-hour time. Only the file's name is printed, so a script can pass it to another command. An existing file is never replaced: a second run in the same format within the same second fails.

### Examples

```
$ mac-devices --only system,audio-outputs,disks
my-mac
MacBook Air (13-inch, M4, 2025)    10 CPU cores (6E/4P)
Apple M4, 32 GB memory             10 GPU cores
macOS 26.7.3                       16 ANE cores

3 devices: 2 physical, 1 virtual

Audio outputs (2)
  NAME                  STATUS   CHANNELS  SAMPLE RATE  TRANSPORT  MANUFACTURER            ID
  BlackHole 2ch         Virtual  2         48 kHz       Virtual    Existential Audio Inc.  BlackHole2ch_UID
  MacBook Air Speakers  Default  2         44.1 kHz     Built-in   Apple Inc.              BuiltInSpeakerDevice

Disks (1)
  NAME               SIZE  INTERNAL  REMOVABLE  TRANSPORT     ID
  APPLE SSD AP1024Z  1 TB  yes       no         Apple Fabric  disk0
```

List the names of all virtual devices:

```
jq -r '.devices[].name' "$(mac-devices --json --virtual)"
```

List the USB devices connected to a hub, using the hub's ID:

```
jq -r '.devices[] | select(.details.parent == "0x00100000") | .name' "$(mac-devices --json --only usb)"
```

Save a web page and open it:

```
open "$(mac-devices --html)"
```

## Order of devices

Device types always appear in the same order, and text, JSON and HTML list the devices of each type in the same order:

| Type | Order |
|---|---|
| Cameras, microphones, audio outputs, displays, volumes | Name, then ID |
| Disks | BSD name |
| USB | ID, which puts each hub before the devices connected to it |
| Thunderbolt | Position in the chain, then name, then ID |
| Bluetooth | Connected devices first, then name, then ID |
| Network interfaces | Interfaces with a link first and those without one last, then BSD name |

Names ignore case, and numbers in names and BSD names are compared by value, so `disk2` comes before `disk10`.

## Text output

A column is left out when none of the devices has a value for it. A category whose table is too wide for the terminal window is shown as a list of labels and values instead.

Color is used only in a terminal, and never when `NO_COLOR` is set. Output sent to a pipe or file has no color and always uses tables. For scripts, use `--json`.

## HTML output

`--html` saves a single page with everything inline. It loads nothing from the network, so it can be opened offline or sent as one file. It follows the light or dark setting of the system unless you pick one with the sun and moon buttons, and has a search box that highlights matches as you type, a filter for physical and virtual devices, and buttons that copy IDs.

The top of the page describes the Mac itself, unless `system` is left out.

Bluetooth devices that are not connected and network interfaces without a link are folded away at the end of their section. Click the line that counts them to show them. Searching, filtering and printing open them automatically. The browser's own search (Command-F) may not find text that is folded away, so use the search box instead.

Press `/` to search and `Esc` to clear the search and filter. If a device type could not be read, the page says why.

## JSON output

The output is an object with two parts. Each is left out when it was not requested.

| Field | Meaning |
|---|---|
| `system` | The Mac itself |
| `devices` | An array of devices. It is empty when none were found. |

Device types that could not be read are missing from `devices`, and the exit status is 1.

`system` has these fields. Any that macOS does not report are left out.

| Field | Meaning |
|---|---|
| `hostname` | Local hostname |
| `modelName` | Model, such as `MacBook Air (13-inch, M4, 2025)` |
| `chip` | Chip, such as `Apple M4` |
| `memory` | Memory in bytes |
| `osVersion` | macOS version, such as `26.7.3` |
| `cpuCores`, `gpuCores`, `neuralEngineCores` | Number of cores |
| `coreGroups` | The `name` and `count` of each kind of CPU core, slowest first. Empty when there is only one kind. |

Each device has these fields. `manufacturer` and `transport` are left out when macOS does not report them. `manufacturer` is also left out for Bluetooth microphones and audio outputs, because macOS reports Apple whoever made them.

| Field | Meaning |
|---|---|
| `category` | One of the names accepted by `--only`, except `system` |
| `name` | Name reported by macOS |
| `manufacturer` | Manufacturer. For displays, the three-letter maker code, such as `DEL` for Dell. |
| `identifier` | UID, UUID, address or BSD name, depending on the category |
| `transport` | How the device is attached |
| `isVirtual` | Whether the device is virtual |
| `details` | Values specific to the category. Sizes are in bytes. |

BSD names such as `disk4` can change after a restart or reconnection. A monitor's UUID can change when it is connected through a different input, such as USB-C instead of DisplayPort. A USB camera's identifier changes when it is moved to another port. To recognize a monitor reliably, use `serial` in `details`, which is included when macOS reports it.

## How virtual devices are identified

- **Cameras and audio:** the driver declares itself virtual. Aggregate audio devices also count as virtual.
- **Disks and volumes:** the disk is a disk image, or the volume is stored on one.
- **Displays:** no connected hardware matches the display. This is inferred, so it can be wrong.
- **Network interfaces:** the interface is a bridge, VLAN or bond, which are built on top of other interfaces.

USB, Thunderbolt and Bluetooth devices are always reported as physical.

## Exit status

| Status | Meaning |
|---|---|
| 0 | Success |
| 1 | At least one device type could not be read. The others are still reported. Also used when the output file could not be saved. |
| 64 | Invalid arguments |

## Notes

- A device can appear more than once. A USB webcam is listed under both cameras and USB, and an audio device with inputs and outputs is listed under both.
- VPN tunnels and internal macOS interfaces are not listed. Some unfamiliar inactive Ethernet interfaces can appear, because macOS creates them for its USB-C ports.
- Output can include the hostname, serial numbers and MAC addresses. Check it before sharing. `--exclude system` leaves out the hostname, but device names can still contain yours.
- A USB device connected through a hub has the hub's ID as its parent. USB IDs depend on the port, so they change when a device is moved. A USB 3 hub is listed as two hubs, one for USB 2 devices and one for USB 3 devices.
- Network interfaces show a link speed (`linkMbps` in JSON) only while the link is up. Wi-Fi never shows it, because its speed changes constantly.
- A display that mirrors another shows that display's ID under "Mirrors" (`mirrors` in JSON), and reports the resolution it is showing.
- Only paired Bluetooth devices are listed. Reading them needs Bluetooth access, which macOS may not grant over SSH. The exit status is then 1, unless you use `--exclude bluetooth`.
- See [KNOWN_ISSUES.md](KNOWN_ISSUES.md) for limitations and untested hardware.

## License

[MIT](LICENSE)
