# Usage details

The [README](../README.md) lists the options. The JSON fields are described in [json.md](json.md), and limitations in [KNOWN_ISSUES.md](KNOWN_ISSUES.md).

## Choosing device types

The `LIST` given to `--only` or `--exclude` is separated by commas and ignores case.

`system` is the Mac itself: local hostname, model, chip, memory, macOS version, and the number of CPU, GPU and Neural Engine (ANE) cores. `6E/4P` means six efficiency and four performance cores. Anything macOS does not report is left out. `--virtual` and `--physical` do not affect it.

In scripts, prefer `--only`. Device types added in later versions will appear in `--exclude` output.

## Saved files

`--json` and `--html` save to `devices--YYMMDD.hhmmss.json` or `devices--YYMMDD.hhmmss.html` in the current directory, using the local date and 24-hour time. Only the file's name is printed, so a script can pass it to another command. An existing file is never replaced: a second run in the same format within the same second fails.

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

`--html` saves a single page with everything inline. It loads nothing from the network, so it can be opened offline or sent as one file. It follows the light or dark setting of the system unless you pick one with the sun and moon buttons, and has a search box that highlights matches as you type, a filter for physical and virtual devices, a checkbox that shows or hides each device type, and buttons that copy IDs.

The top of the page describes the Mac itself, unless `system` is left out.

Bluetooth devices that are not connected and network interfaces without a link are folded away at the end of their section. Click the line that counts them to show them. Searching, filtering and printing open them automatically. The browser's own search (Command-F) may not find text that is folded away, so use the search box instead.

Uncheck a device type to hide its section, or use "All" and "None" to change every type at once. The search only covers the types that are checked, and only those are printed. The counts at the top of the page always include every type. Clicking a device type at the top checks it again if it was hidden. A page with a single device type has no checkboxes.

Press `/` to search and `Esc` to clear the search and the physical or virtual filter. `Esc` does not change the checkboxes. If a device type could not be read, the page says why.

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

## Make targets

```
make            # optimized build: .build/release/mac-devices
make debug      # debug build: .build/debug/mac-devices
make run        # build, then list all devices
make html       # build, then write .build/release/devices--YYMMDD.hhmmss.html
make json       # build, then write .build/release/devices--YYMMDD.hhmmss.json
make test       # run the unit tests
make clean      # remove build output
make screenshot # recreate the README image, see docs/create_screenshot
```
