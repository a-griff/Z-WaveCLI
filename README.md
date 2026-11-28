<img src="logo.png" alt="ZWaveCLI Logo" width="300" />

# Z-Wave CLI (zwavecli)

**Linux | Perl and C++ | Standalone Z-Wave Control**

## Overview

ZWaveCLI is a lightweight, standalone command-line
utility for controlling and managing Z-Wave devices
through USB Z-Wave controllers on Linux.

Designed for system administrators, developers,
home automation enthusiasts and shell scripting,
ZWaveCLI provides direct access to Z-Wave networks
without requiring an entire home automation platform.

## Features

- Standalone command-line operation.
- Z-Wave network and device management.
- Device inclusion and exclusion.
- Failed-device removal.
- Device identification and enumeration.
- Device control and status verification.
- Support for multiple USB controllers.
- Configurable controller selection.
- Shell scripting and automation support.
- Standardized exit codes and error reporting.
- Lightweight resource usage.
- Portable, self-contained installation.
- Architecture-independent source distribution.
- User-selectable installation directory.
- No required system-wide installation.
- No permanent background daemon.
- No cloud account required.
- No Home Assistant, Docker or Python required.

## Documentation

Each release is self-contained and includes its own
documentation in its docs directory.

Refer to the documentation included with your
selected release:

| Document | Description |
|---|---|
| INSTRUCTIONS.md | Requirements, compilation, installation, configuration and removal |
| COMMANDS.md | Available commands, syntax, examples and exit codes |
| SUPPORTED_DEVICES.md | Tested controllers, devices and hardware compatibility |

## Architecture

ZWaveCLI uses a Perl command-line frontend, a custom
C++ shared library and a modified OpenZWave library.

The project emphasizes portability, simplicity,
minimal resource consumption and independence
from distribution-specific installation methods.

## Acknowledgments

ZWaveCLI builds upon the work of the
[OpenZWave project](https://github.com/OpenZWave/open-zwave)
and [FFI::Platypus](https://metacpan.org/pod/FFI::Platypus).

ZWaveCLI is an independent project and is not
affiliated with or endorsed by the Z-Wave Alliance.
