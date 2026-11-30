# ZWaveCLI 1.1 — Command reference

This document describes the commands implemented in version 1.1. See [INSTRUCTIONS.md](INSTRUCTIONS.md) for building, configuring and removing the application.

## Usage

The examples below use `zwavecli` as shorthand for the executable. Use `./zwavecli` when running from the release directory unless it is already on your PATH.

```text
zwavecli [-d DEVICE] COMMAND
zwavecli [-d DEVICE] NODE COMMAND
zwavecli [-d DEVICE] ALIAS COMMAND
```

### Controller commands

| Command | Description |
| --- | --- |
| `zwavecli query` | Display controller information |
| `zwavecli region list` | List recognized RF regions |
| `zwavecli region REGION` | Configure RF region |
| `zwavecli alias list` | List device aliases |
| `zwavecli list` | List registered nodes |
| `zwavecli add` | Include a new Z-Wave device |
| `zwavecli remove` | Perform normal device exclusion |
| `zwavecli version` | Display program version |
| `zwavecli help` | Display command-line help |

### Device commands

| Command | Description |
| --- | --- |
| `zwavecli NODE info` | Display device information |
| `zwavecli NODE query` | Display device information and live status |
| `zwavecli NODE alias NAME` | Assign a device alias |
| `zwavecli ALIAS alias remove` | Remove a device alias |
| `zwavecli NODE on` | Turn a binary switch ON |
| `zwavecli NODE off` | Turn a binary switch OFF |
| `zwavecli NODE status` | Query current switch status |
| `zwavecli NODE remove` | Remove a failed or unreachable node |

### Options

| Option | Description |
| --- | --- |
| `-d DEVICE`, `--device DEVICE` | Override serial device |
| `-h`, `--help` | Display help |
| `-v`, `--version` | Display version |

## Examples

### List registered devices

```bash
zwavecli list
```

Example output:

```text
1,2,3
```

Node 1 is the controller in the tested SONOFF network. Node 2 is the Minoston plug-in switch and Node 3 is the UltraPro wall switch. Node IDs are assigned by the controller and may change when a device is excluded and included again.

### Include a device

```bash
zwavecli add
```

When prompted, activate the device's pairing mode using its manufacturer-specific procedure. On the tested Minoston switch, this is three quick button presses. Do not repeat the procedure while the device is already in pairing mode.

```text
Activate pairing mode on the Z-Wave device now.
Preparing Inclusion mode...
Inclusion mode ACTIVE (30 seconds).
Verifying network membership...
Inclusion successful: node 8
```

Use `zwavecli list` to obtain the assigned node ID. Verify device functionality after inclusion.

### Exclude a device

```bash
zwavecli remove
```

Normal exclusion requires participation from the device. For reliable membership verification, use the controller that currently owns the device. General exclusion of a device belonging to another network may succeed at the device while the CLI reports failure because local membership did not change. Activate its pairing or exclusion mode as prompted, using the manufacturer's procedure.

```text
Activate pairing mode on the Z-Wave device now.
Preparing Exclusion mode...
Exclusion mode ACTIVE (30 seconds).
Verifying network membership...
Exclusion successful: node 8
```

### Remove a failed device

```bash
zwavecli 8 remove
```

This command removes a failed or unreachable device from the controller's network without requiring physical interaction with the device.

```text
Removing failed node 8...
Node 8 removed
```

The controller may reject removal if the device is still functioning or has not been classified as failed. The utility also prevents removal of the controller itself.

Unlike normal exclusion, failed-node removal does not necessarily clear the network information stored inside the removed device. If the device is later recovered, it may require normal exclusion before it can be included again.

### Control a switch

```bash
zwavecli 2 on
zwavecli 2 off
```

Successful ON/OFF operations produce no standard output. The utility verifies the requested state and returns a nonzero exit code if verification fails.

### Query live status

```bash
zwavecli 2 status
```

Possible output:

```text
ON
```

```text
OFF
```

```text
UNKNOWN
```

`UNKNOWN` indicates that the current state could not be verified and is accompanied by a nonzero exit code. Invalid or nonexistent nodes are reported as errors.

### Display device information

```bash
zwavecli 2 info
```

Example output (abbreviated):

```text
Node:             2
Manufacturer:     Unknown: id=0312
Product:          Unknown: type=ff00, id=ff0c
Device Type:      On/Off Power Switch
Name:             Unknown
Manufacturer ID:  0x0312
Product Type:     0xff00
Product ID:       0xff0c
Listening:        Yes
Routing:          Yes
Awake:            Yes
Failed:           No
Capabilities:
  0x20  COMMAND_CLASS_BASIC (v2)
  0x25  COMMAND_CLASS_SWITCH_BINARY (v2)
  0x72  COMMAND_CLASS_MANUFACTURER_SPECIFIC (v2)
```

Manufacturer and product names depend on the OpenZWave device database. Unknown names do not necessarily indicate an unsupported or malfunctioning device. Information is based on OpenZWave's discovered and cached device data.

## Exit Codes

| Code | Meaning |
| --- | --- |
| 0 | Successful operation |
| 1 | Controller initialization or communication failure |
| 2 | Invalid arguments or configuration |
| 3 | Node or alias not found |
| 4 | Operation failed or could not be verified |
| 5 | Operation timed out |

Normal command results are written to standard output. Errors, warnings and operation progress messages are written to standard error.

Inclusion and exclusion results are checked against independently enumerated network membership. If membership changes without a confirmed controller completion notification, the utility reports the discrepancy and returns a nonzero exit code rather than incorrectly reporting a simple timeout.

## Shell Scripting

Z-Wave CLI is designed to be used directly from shell scripts, cron jobs and other automation systems.

```bash
#!/bin/bash

NODE=2

if zwavecli "$NODE" on; then
    echo "Switch turned on successfully"
else
    rc=$?
    echo "Switch operation failed (exit code $rc)" >&2
    exit "$rc"
fi
```

Example status-based automation:

```bash
if state=$(zwavecli 2 status); then
    case "$state" in
        ON)  echo "Switch is on" ;;
        OFF) echo "Switch is off" ;;
    esac
else
    echo "Unable to determine switch status" >&2
fi
```

Avoid running multiple commands concurrently against the same serial controller. Concurrent access has not been validated.


## Controller Query

    zwavecli query

Displays available controller information:

- Manufacturer and product identification.
- Serial device.
- Firmware and protocol versions.
- Serial API version.
- Home ID and controller Node ID.
- Controller capabilities.
- Registered Node IDs.
- Configured RF region.
- Device aliases.

Unknown manufacturer or product names do not necessarily
indicate unsupported hardware.

## Device Query

    zwavecli 2 query
    zwavecli kitchen1 query

Displays device identification, aliases, capabilities and
verified live binary switch status.

OpenZWave information is based on discovered and cached data.
Live switch status is reported separately.

Unsupported or unresponsive devices may report:

    Switch State: Unavailable or unsupported

Device query can succeed even when live status is unavailable.
Use the status command when verified state is required.

The original info and status commands remain unchanged.

## RF Region Commands

List recognized regions:

    zwavecli region list

Configure the appropriate region:

    zwavecli region US
    zwavecli region EU

Recognized region identifiers:

| Region | Code | Description |
|---|---|---|
| EU | 0x00 | Europe |
| US | 0x01 | United States |
| ANZ | 0x02 | Australia/New Zealand |
| HK | 0x03 | Hong Kong |
| IN | 0x05 | India |
| IL | 0x06 | Israel |
| RU | 0x07 | Russia |
| CN | 0x08 | China |
| US_LR | 0x09 | United States Long Range |
| EU_LR | 0x0B | Europe Long Range |
| JP | 0x20 | Japan |
| KR | 0x21 | South Korea |

Region names are case-insensitive.

Hardware and firmware support may vary.
Use only the region appropriate for your location.

No configuration write occurs when the requested region
is already configured.

A changed region is read back for verification.
Restart the controller to activate the new setting.

ZWaveCLI does not automatically restart the controller.

Display the configured region using:

    zwavecli query

The region command without an argument is invalid.

Region discovery has been tested on both controllers.
Actual region changes remain untested.

## Device Aliases

### Assign an alias

    zwavecli 2 alias kitchen1

Example output:

    Alias assigned: kitchen1 -> Node 2

The node must exist on the selected network.

Alias names must begin with a letter and may contain
letters, numbers, underscores and hyphens.

Maximum alias length is 64 characters.
Reserved command names cannot be used as aliases.

Aliases are case-insensitive.
Duplicate aliases assigned to different nodes are rejected.
Multiple aliases may refer to the same node.

### Use an alias

    zwavecli 2 on
    zwavecli kitchen1 on
    zwavecli kitchen1 off
    zwavecli kitchen1 status
    zwavecli kitchen1 info
    zwavecli kitchen1 query

Numeric and named addressing are interchangeable.

Successful ON/OFF commands produce no standard output.
Status continues to return ON, OFF or UNKNOWN.

### List aliases

    zwavecli alias list

Aliases are listed for the selected controller network.
Independent networks may use identical alias names.

### Remove an alias

    zwavecli kitchen1 alias remove

This removes the alias without removing the device.

WARNING: The following command invokes failed-node removal:

    zwavecli kitchen1 remove

These commands perform different operations.

### Automatic alias cleanup

Aliases associated with affected Node IDs are automatically
removed when ZWaveCLI detects membership changes during
inclusion, exclusion or successful failed-node removal.

Membership changes performed using external software may
leave stale aliases. Review aliases after such changes.

Automatic cleanup passed simulated membership-change tests.
Physical exclusion cleanup remains untested.

### Alias storage

Aliases are stored in aliases.conf in the application directory.
Database locking and atomic file replacement are used.

Aliases are associated with controller Home IDs rather
than serial device paths.

Unknown aliases return exit code 3.
Invalid alias arguments return exit code 2.
Duplicate assignment to another node returns exit code 4.

