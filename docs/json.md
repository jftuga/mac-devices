# JSON output

`mac-devices --json` saves JSON to a file and prints the file's name. See [saved files](usage.md#saved-files) for how it is named.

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

## Example

List the USB devices connected to a hub, using the hub's ID:

```
jq -r '.devices[] | select(.details.parent == "0x00100000") | .name' "$(mac-devices --json --only usb)"
```
