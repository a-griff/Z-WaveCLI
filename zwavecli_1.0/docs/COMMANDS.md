# ZWaveCLI 1.0 — Command reference

This document describes the commands implemented in version 1.0. See [INSTRUCTIONS.md](INSTRUCTIONS.md) for building, configuring and removing the application.

## Usage

The examples below use `zwavecli` as shorthand for the executable. Use `./zwavecli` when running from the release directory unless it is already on your PATH.

```text
zwavecli [-d DEVICE] COMMAND
zwavecli [-d DEVICE] NODE COMMAND
```

### Controller commands

| Command | Description |
| --- | --- |
| `zwavecli list` | List registered nodes |
| `zwavecli add` | Include a new Z-Wave device |
| `zwavecli remove` | Perform normal device exclusion |
| `zwavecli version` | Display program version |
| `zwavecli help` | Display command-line help |

### Device commands

| Command | Description |
| --- | --- |
| `zwavecli NODE info` | Display device information |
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
| 3 | Node not found |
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

## Controller and RF queries

Version 1.0 does not implement `query` or `region` commands. The existing `info` and `status` commands provide device information and live binary switch status, respectively.
