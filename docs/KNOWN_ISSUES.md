# Known Issues

## Not tested on real hardware

This code has not been run against a real device or setup of this kind:

- Two monitors of the same model. Telling them apart is covered only by unit tests.
- DV-style (muxed) cameras
- Bluetooth microphones and Bluetooth LE audio devices
- Network volumes other than SMB
- Intel Macs. The Intel display matching is based on Apple's headers, not a live run.

## Silent zeros for audio and cameras

If the macOS audio or camera service is unavailable, those devices are listed under "None found" with no error and the exit status can still be 0. The audio call reports success in this case, so it cannot be told apart from having no devices.

## Displays that may be labelled wrongly

No public macOS API was found that identifies virtual displays, so any display without a matching hardware connection is reported as virtual. Displays created in software were identified correctly in testing.

These are probably reported as virtual too, but have not been tested:

- DisplayLink monitors, which are physical but driven in software
- Sidecar and AirPlay displays

A virtual display that copies the vendor and product ID of a connected monitor would be reported as physical.

## Details missing on Intel Macs

External displays on Intel Macs show `External` instead of the connection type, and have no `serial`. No source for either has been found there.

The model name, GPU cores and Neural Engine cores are also left out there, because their sources exist only on Apple silicon.

## Core counts checked on two chips

The model name and the GPU and Neural Engine core counts come from undocumented IOKit properties, checked only on an M4 MacBook Air and an M4 Pro MacBook Pro. If another chip or a later macOS version names them differently, they are left out of the output.

## Bluetooth devices that may be missing

Only devices in the macOS pairing list are shown. Bluetooth LE accessories that connect without normal pairing may not appear.

## Bluetooth over SSH

Bluetooth may be reported as "Could not be read", with exit status 1, when the program is run over SSH. On the Mac where this was tested, macOS neither granted access nor asked for it, although the same program could read Bluetooth in a terminal there. To avoid this, run it in a terminal on the Mac itself, or use `--exclude bluetooth`.

## Unresponsive network shares

There is no timeout when reading mounted volumes, so an unreachable network share can delay the output. With an SMB share whose server was unplugged, the first run took 13 seconds and then finished normally. Later runs took under a second. The share was still listed, with its last known size and free space.

Other share types have not been tested and could wait longer. To avoid the delay, use `--exclude volumes`. `--only disks` is not affected.
