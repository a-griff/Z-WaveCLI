<img src="logo.png" alt="ZWaveCLI Logo" width="300" />

# Z-Wave CLI (zwavecli)

**Linux | Perl and C++ | Standalone Z-Wave control**

**Current release: 1.0**

- [Build, installation and removal instructions](zwavecli_1.0/docs/INSTRUCTIONS.md)
- [Command reference](zwavecli_1.0/docs/COMMANDS.md)
- [Tested hardware](zwavecli_1.0/docs/SUPPORTED_DEVICES.md)
- [Version 1.0 source directory](zwavecli_1.0/)

## Overview

Z-Wave CLI is a lightweight, standalone command-line utility for controlling and managing Z-Wave devices through a USB Z-Wave controller on Linux.

The project is designed for system administrators, developers, home automation enthusiasts and anyone who wants direct command-line access to Z-Wave devices without installing an entire home automation platform or running a permanent background daemon.

It uses a Perl command-line frontend, a custom C++ shared library and a modified version of OpenZWave.

## Features

- Standalone command-line operation without a background daemon.
- Device inclusion and normal exclusion.
- Removal of failed, broken or unreachable devices.
- Protection against accidental removal of the controller itself.
- Enumeration of registered Z-Wave nodes.
- Device identification and command-class information.
- Binary switch ON/OFF control with status verification.
- Live device status queries.
- Automatic legacy 8-bit node addressing on supported bridge controllers.
- Independent network membership verification after inclusion and exclusion.
- Configurable serial device and command-line override.
- Standardized error messages and exit codes for shell scripting.
- No requirement for Python, Docker, Home Assistant or a cloud account.

## Compatibility and portability

Version 1.0 supports tested Zooz and SONOFF 800-series USB controllers and binary ON/OFF switches, including the Minoston MP31Z and UltraPro ZWN4017. See the tested hardware list above for details.

The application is designed to build and run entirely within a user-selected directory, without a system-wide installation, root privileges, a GUI, or a permanent service. The original development installation has been hardware-tested on Raspberry Pi 2 (32-bit ARM); both native shared libraries have also compiled successfully on Slackware x86-64. Full portable runtime testing on Slackware and other platforms remains pending.

## Project status

Version 1.0 is the first usable release. Current device control targets binary switches. Secure S2 inclusion, Z-Wave Long Range and additional device classes are not supported or validated. Controller queries and RF region management are planned, not available in this release.

Each version is distributed in its own directory with its source, build tools and documentation.

## License

The license for the original Z-Wave CLI code has not yet been selected. OpenZWave and other third-party components remain subject to their respective licenses. Their license notices and applicable source distribution requirements must be preserved.

## Acknowledgments

This project builds upon the work of the [OpenZWave project](https://github.com/OpenZWave/open-zwave) and uses [FFI::Platypus](https://metacpan.org/pod/FFI::Platypus) to interface Perl with the native C++ bridge.

Z-Wave CLI is an independent project and is not affiliated with or endorsed by the Z-Wave Alliance, Zooz, SONOFF, Minoston, Jasco or UltraPro.
