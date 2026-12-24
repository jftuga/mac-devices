# Builds the mac-devices command-line tool with Swift Package Manager.
# "make" produces an optimized binary, and "make debug" an unoptimized one with debug symbols.

.DEFAULT_GOAL := build
.PHONY: build debug run html json test clean

# Output: .build/release/mac-devices
build:
	swift build -c release

# Output: .build/debug/mac-devices
# The debug configuration passes -Onone, -g and -DDEBUG to the compiler.
debug:
	swift build -c debug

# Builds first, so the binary always exists and is current.
run: build
	.build/release/mac-devices

# Output: .build/release/devices.html
# Written to a file because build messages would mix with the page on stdout.
html: build
	.build/release/mac-devices --html > .build/release/devices.html

# Output: .build/release/devices.json
json: build
	.build/release/mac-devices --json > .build/release/devices.json

test:
	swift test

clean:
	swift package clean
