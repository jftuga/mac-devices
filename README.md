# mac-devices

A macOS command-line tool that lists physical and virtual devices: cameras, microphones, audio outputs, displays, disks, mounted volumes, USB, Thunderbolt and paired Bluetooth devices, and network interfaces.

It reads macOS frameworks directly and has no third-party dependencies.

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
make          # optimized build: .build/release/mac-devices
make debug    # debug build: .build/debug/mac-devices
make run      # build, then list all devices
make html     # build, then write .build/release/devices.html
make json     # build, then write .build/release/devices.json
make test     # run the unit tests
make clean    # remove build output
```

## Usage

```
mac-devices [--json | --html] [--only LIST | --exclude LIST] [--virtual | --physical]
```

| Option | Effect |
|---|---|
| `-j`, `--json` | Print a JSON array instead of tables |
| `-H`, `--html` | Print a standalone web page instead of tables |
| `-o`, `--only LIST` | Show only these devices |
| `-e`, `--exclude LIST` | Show all devices except these |
| `-v`, `--virtual` | Show only virtual devices |
| `-p`, `--physical` | Show only physical devices |
| `-V`, `--version` | Show the version |
| `-h`, `--help` | Show help |

`LIST` is separated by commas and ignores case. The names are `cameras`, `microphones`, `audio-outputs`, `displays`, `disks`, `volumes`, `usb`, `thunderbolt`, `bluetooth` and `network`.

In scripts, prefer `--only`. Device types added in later versions will appear in `--exclude` output.

### Examples

```
$ mac-devices --only audio-outputs,disks
Audio outputs (2)
  NAME                  TYPE      TRANSPORT  MANUFACTURER            ID                    DETAILS
  BlackHole 2ch         virtual   Virtual    Existential Audio Inc.  BlackHole2ch_UID      channels=2, default=no, sampleRateHz=48000
  MacBook Air Speakers  physical  Built-in   Apple Inc.              BuiltInSpeakerDevice  channels=2, default=yes, sampleRateHz=44100

Disks (1)
  NAME               TYPE      TRANSPORT     MANUFACTURER  ID     DETAILS
  APPLE SSD AP1024Z  physical  Apple Fabric  -             disk0  internal=yes, removable=no, size=1 TB
```

List the names of all virtual devices:

```
mac-devices --json --virtual | jq -r '.[].name'
```

List the USB devices connected to a hub, using the hub's ID:

```
mac-devices --json --only usb | jq -r '.[] | select(.details.parent == "0x00100000") | .name'
```

Save a web page and open it:

```
mac-devices --html > devices.html && open devices.html
```

## HTML output

`--html` prints a single page with everything inline. It loads nothing from the network, so it can be opened offline or sent as one file. It follows the light or dark setting of the system unless you pick one with the sun and moon buttons, and has a search box that highlights matches as you type, a filter for physical and virtual devices, and buttons that copy IDs.

Press `/` to search and `Esc` to clear the search and filter. If a device type could not be read, the page says why.

## JSON output

Each device has these fields. `manufacturer` and `transport` are left out when macOS does not report them. `manufacturer` is also left out for Bluetooth microphones and audio outputs, because macOS reports Apple whoever made them.

| Field | Meaning |
|---|---|
| `category` | One of the names accepted by `--only` |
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
| 1 | At least one device type could not be read. The others are still printed. |
| 64 | Invalid arguments |

## Notes

- A device can appear more than once. A USB webcam is listed under both cameras and USB, and an audio device with inputs and outputs is listed under both.
- VPN tunnels and internal macOS interfaces are not listed. Some unfamiliar inactive Ethernet interfaces can appear, because macOS creates them for its USB-C ports.
- Output can include serial numbers and MAC addresses. Check it before sharing.
- A USB device connected through a hub has the hub's ID as `parent`. USB IDs depend on the port, so they change when a device is moved. A USB 3 hub is listed as two hubs, one for USB 2 devices and one for USB 3 devices.
- Network interfaces show `linkMbps` only while the link is up. Wi-Fi never shows it, because its speed changes constantly.
- A display that mirrors another has that display's ID as `mirrors`, and reports the resolution it is showing.
- Only paired Bluetooth devices are listed, with connected devices first.
- See [KNOWN_ISSUES.md](KNOWN_ISSUES.md) for limitations and untested hardware.

## License

[MIT](LICENSE)
