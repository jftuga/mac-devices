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

# Output: .build/release/devices--YYMMDD.hhmmss.html
# Runs in the build directory because the file is saved in the current directory.
html: build
	cd .build/release && ./mac-devices --html

# Output: .build/release/devices--YYMMDD.hhmmss.json
json: build
	cd .build/release && ./mac-devices --json

test:
	swift test

clean:
	swift package clean
