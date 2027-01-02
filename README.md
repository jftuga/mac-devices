# mac-devices

A macOS command-line tool that describes your Mac and lists its physical and virtual devices: cameras, microphones, audio outputs, displays, disks, volumes, USB, Thunderbolt, Bluetooth and network interfaces. It has no third-party dependencies.

## AI Disclaimer

This program was vibe-coded with Claude Opus 5.6 on high effort. Use it at your own risk. The author is not responsible for incorrect or missing device information, data loss, disclosure of personal data in saved output, or any other damages from its use. It is provided without warranty under the [MIT License](LICENSE).

![Web page saved by mac-devices --html: a drawing of a Mac connected to each device type, above a searchable list of devices](docs/screenshot-light.png)

*The page saved by `mac-devices --html`. The hostname, user name and hardware IDs are fictitious, and only some device types are listed.*

## Install

```
brew install jftuga/tap/mac-devices
```

Requires macOS 14 or later. The Homebrew binary is for Apple Silicon only.

To build from source, including on an Intel Mac, install Xcode with Swift 6 or later and run `make`. The binary is `.build/release/mac-devices`.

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

`LIST` is comma-separated: `system` (the Mac itself), `cameras`, `microphones`, `audio-outputs`, `displays`, `disks`, `volumes`, `usb`, `thunderbolt`, `bluetooth`, `network`.

```
$ mac-devices --only system,audio-outputs
my-mac
MacBook Air (13-inch, M4, 2025)    10 CPU cores (6E/4P)
Apple M4, 32 GB memory             10 GPU cores
macOS 26.7.3                       16 Neural Engine cores

Audio outputs (2)
  NAME                  STATUS   CHANNELS  SAMPLE RATE  TRANSPORT  MANUFACTURER            ID
  BlackHole 2ch         Virtual  2         48 kHz       Virtual    Existential Audio Inc.  BlackHole2ch_UID
  MacBook Air Speakers  Default  2         44.1 kHz     Built-in   Apple Inc.              BuiltInSpeakerDevice
```

`--json` and `--html` save to a new file in the current directory and print its name:

```
open "$(mac-devices --html)"
jq -r '.devices[].name' "$(mac-devices --json --virtual)"
```

Output can include your hostname, serial numbers and MAC addresses. Check it before sharing.

## Documentation

[Usage details](docs/usage.md) | [JSON output](docs/json.md) | [Known issues](docs/KNOWN_ISSUES.md)
