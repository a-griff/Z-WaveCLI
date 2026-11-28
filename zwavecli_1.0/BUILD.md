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
- A Z-Wave USB serial controller and permission to read and write its device.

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
  BUILD.md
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

## Use

```sh
./zwavecli version
./zwavecli -d /dev/ttyACM0 list
./zwavecli -d /dev/ttyUSB1 list
./zwavecli -d /dev/ttyUSB1 2 status
```

Set `DEVICE` in the root `zwavecli.conf` to the controller's actual serial
path. A persistent `/dev/serial/by-id/` path is recommended. You can run the
executable by its full path from any working directory. No PATH modification
is required. Do not run concurrent commands against the same controller or
share a writable runtime directory between concurrent sessions.

OpenZWave options, including network security settings, are in
`config/openzwave/options.xml` (or a local override in `runtime/options.xml`).
The runtime directory and configuration must be writable by the user.
Back up any security keys before transferring an existing network. Paired
node membership remains in the controller's nonvolatile memory. On a new
controller, ensure the RF region matches the switches; version 1.0 does not
yet expose a region-setting command.

## Architecture portability

Rebuild the `.so` libraries on the target system. Do not copy ARM binaries to
x86, 32-bit binaries to a 64-bit Perl process, or vice versa. Raspberry Pi OS,
Slackware and other Linux distributions are intended targets; the exact
compiler, libc, Perl and FFI versions must be compatible. For a different
architecture use a fresh source copy (or remove `.build/` before rebuilding).
The existing CLI has been hardware-tested on Raspberry Pi 2 with Zooz and
Sonoff. This local-path packaging still needs a native build and controller
smoke test on the intended distributions.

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
