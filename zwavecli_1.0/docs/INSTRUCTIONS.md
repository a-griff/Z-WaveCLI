# ZWaveCLI 1.0 — build, run and remove

ZWaveCLI is a standalone Linux command-line application. It does not require a
web server, background daemon, Docker, Python or system-wide installation.

## Choose your directory

ZWaveCLI can be installed anywhere you have read, write and execute permission.
For example, `~/zwavecli`, `~/Projects/Z-Wave/zwavecli_1.0`, or a directory on
another mounted filesystem. There is no mandatory location. Build and run as
your normal user. The directory must not be on a filesystem mounted `noexec`.
The application finds its configuration and libraries relative to its own
executable, not the current working directory. You may move the complete
built directory to another location on the same compatible Linux system.

## Requirements

- Linux on x86, x86-64, ARM or AArch64.
- Bash, GNU Make, GCC/G++, binutils and standard GNU/Linux utilities.
- Perl with FFI::Platypus and FFI::Platypus::Buffer, including its native
  dependencies (libffi).
- A compatible Z-Wave USB serial controller (see [SUPPORTED_DEVICES.md](SUPPORTED_DEVICES.md)) and permission to read and write its device.

Install missing prerequisites using your distribution's preferred method.
The build does not install packages, invoke sudo, edit system configuration,
or register libraries with ldconfig. On Slackware, a standard development
installation supplies the compiler and build tools; obtain FFI::Platypus
separately if it is not already installed. The vendored OpenZWave build uses
its bundled TinyXML and disables HID support; no separate OpenZWave package
is required for USB serial controllers such as Zooz and Sonoff.

## Build and installation

Obtain the complete `zwavecli_1.0` release directory, including `src`, `config`,
`patches`, and `vendor/open-zwave`. Put it in your chosen location. Enter it and
run:

```sh
make
```

Alternatively, run `bash build.sh` or `make install` (both build in place).
The build uses one compilation job by default to limit memory use on older
Raspberry Pis. On a larger machine, optionally use `JOBS=4 make`.

The bundled OpenZWave source already includes the controller compatibility
patches. Do not apply the patch a second time. The build checks for the
required patch markers and compiles the library for the host architecture.
It also creates local-path copies of the existing Perl and C++ sources,
without changing their Z-Wave command logic, and builds the bridge against
that library. Compilation output goes to `.build/build.log`; failures print
only the last 15 lines. The full OpenZWave source is needed, not only its
headers or the patch file.

After a successful build, the directory contains:

```text
zwavecli_1.0/                 # Name and location are your choice
  zwavecli                    # Generated executable Perl script
  zwavecli.conf               # Local CLI configuration
  VERSION
  Makefile
  build.sh
  prepare-local.pl
  docs/
    INSTRUCTIONS.md
    COMMANDS.md
    SUPPORTED_DEVICES.md
  lib/
    libozw_bridge.so
    libopenzwave.so.1.6
    libopenzwave.so -> libopenzwave.so.1.6
  config/
    zwavecli.conf             # Default configuration template
    openzwave/                # Local OpenZWave device database and options
  runtime/                    # Logs, caches, and other runtime files
  .build/                     # Build products and diagnostics
  src/
  patches/
  vendor/
```

The native libraries are loaded from `lib/` in the chosen directory. The
bridge is linked with a relative `$ORIGIN` runtime library search path. No
system OpenZWave installation is required. Do not run `src/zwavecli.pl`
directly: the original source contains legacy system paths; the generated
`zwavecli` executable uses local paths instead.

## Configuration

The serial device path depends on the controller, USB driver and Linux device enumeration. There is no universal serial device path. On our development Raspberry Pi 2, the following assignments were observed:

| Controller | Observed device |
| --- | --- |
| Zooz 800 Series | `/dev/ttyACM0` |
| SONOFF Dongle-PZG23 | `/dev/ttyUSB1` |

These paths are examples, not guaranteed assignments. Identify your controller using:

```bash
ls -l /dev/serial/by-id/
```

Set `DEVICE` in `zwavecli.conf` beside the generated executable to your controller's actual path. The shipped template and legacy fallback use `/dev/ttyACM0`, so change this if your controller uses another path. A persistent `/dev/serial/by-id/` path is recommended, especially with multiple USB devices.

```ini
# Example only; replace with your actual controller ID
DEVICE=/dev/serial/by-id/YOUR_CONTROLLER_ID
```

Use `-d` to override the configured device for a single command:

```bash
./zwavecli -d /dev/ttyACM0 list
./zwavecli -d /dev/ttyUSB1 list
```

The portable executable reads the configuration beside itself, not a system-wide file. OpenZWave options are stored in `config/openzwave/options.xml` (or a local override in `runtime/options.xml`).

Multiple controllers can be used independently with `-d`. Each independent network maintains its own Home ID and node membership in controller nonvolatile memory. A standard Z-Wave switch cannot be paired to two independent networks at once; exclude it from the old network before including it in the new one. Preserve network keys when needed for secure devices. Avoid concurrent access to the same controller or shared runtime directory.

## First run

From the chosen application directory, run `./zwavecli version`, then `./zwavecli list` after configuring the serial device. See [COMMANDS.md](COMMANDS.md) for command syntax, examples and exit codes.

Controllers and switches must use matching regional frequencies. In our SONOFF test, the controller initially reported RF region `0xFF`; inclusion succeeded after setting US (`0x01`) and power-cycling it. Version 1.0 has no built-in RF region command. Use an appropriate external controller configuration tool if needed. Do not change the region of an existing network indiscriminately.

## Architecture portability

Rebuild the `.so` libraries on the target system. Do not copy ARM binaries to
x86, 32-bit binaries to a 64-bit Perl process, or vice versa. Raspberry Pi OS,
Slackware and other Linux distributions are intended targets; the exact
compiler, libc, Perl and FFI versions must be compatible. For a different
architecture use a fresh source copy (or remove `.build/` before rebuilding).
The existing CLI has been hardware-tested on Raspberry Pi 2 with Zooz and
Sonoff. Both native libraries have compiled successfully on Slackware x86-64.
Full portable runtime and controller testing on Slackware and other targets
remain unverified.

## Removal and cleanup

Stop any running ZWaveCLI command. Back up local settings and network keys
if you need them later. Delete the **entire chosen ZWaveCLI directory** to
remove the application, its source, configuration, cache and build products.
Remember to remove the `.so` files as well: `lib/libozw_bridge.so`,
`lib/libopenzwave.so.1.6`, the `lib/libopenzwave.so` symlink, and copies in
`.build/`. Removing only the executable is not a complete uninstall. Deleting
the entire directory removes these automatically. Do not delete unrelated
system libraries or system dependencies.

If upgrading from an older manual installation, separately inspect the
legacy copies of `libozw_bridge.so` and `libopenzwave.so*` in `/usr/local/lib`
or `/usr/local/lib64`, the old `/etc/openzwave` directory and legacy executables.
These are not installed or removed by this build. Remove old files only if
confirmed to belong to your previous installation and no other application
needs them. This is particularly important on the original development Pi.

## Publishing source

Commit the build helpers and documentation, not generated executables,
architecture-specific `.so` files, network keys, runtime caches, or logs.
The supplied `.gitignore` excludes the local build outputs. Keep the vendored
source, its license, and patch files available for rebuilding.

## Architecture

```text
Shell / Automation Script
           |
           v
       zwavecli
    (Perl frontend)
           |
      FFI::Platypus
           |
           v
   libozw_bridge.so
     (C++ bridge)
           |
           v
   Patched OpenZWave
           |
      USB Serial
           |
           v
   Z-Wave Controller
           |
      Z-Wave Network
           |
           v
      Z-Wave Devices
```

## OpenZWave Modifications

The project uses a modified OpenZWave 1.6 development revision based on `3fff11d2`. The upstream revision and patch set are included in the source distribution.

The modifications include:

- Acceptance of bridge-type USB controllers.
- Translation of incoming bridge application-command messages into the legacy format expected by OpenZWave.
- Automatic initialization of legacy 8-bit node addressing on bridge controllers.
- Corrected Serial API setup response handling.
- Supervision bypass for binary switch commands to address observed ON/OFF control failures in the tested configuration.

These modifications are required for the tested hardware configuration. They have not been validated against every OpenZWave-compatible controller or device.

## Security and Operational Limitations

- Secure S2 inclusion is not currently supported.
- The tested development network uses non-secure inclusion; it should not be treated as suitable for security-critical devices.
- Inclusion and exclusion use a 30-second active window. Controller initialization, shutdown and independent membership verification add to the total execution time.
- The portable build directs logs and caches to the application-local `runtime/` directory. The legacy development executable uses its working directory.
- Some devices may remain in pairing or configuration mode briefly after the controller reports successful inclusion.
- A successful membership change does not guarantee that every device capability has been fully interrogated.
