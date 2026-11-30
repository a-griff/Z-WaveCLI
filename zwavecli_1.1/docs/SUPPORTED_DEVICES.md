# ZWaveCLI 1.1 - Supported Devices

## Tested USB Controllers

| Manufacturer | Model | Series |
|---|---|---|
| Zooz | 800 Series USB Stick (ZST39) | 800 |
| SONOFF | Dongle-PZG23 | 800 |

Both controllers work with the same ZWaveCLI software.

The SONOFF may require RF region configuration
before devices can be included.

## Tested Switches

| Manufacturer | Model | Device Type |
|---|---|---|
| Minoston | MP31Z | On/Off Power Switch |
| UltraPro (Jasco) | ZWN4017 | On/Off Wall Switch |

### Minoston MP31Z

- Manufacturer ID: 0x0312
- Product Type: 0xff00
- Product ID: 0xff0c
- Listening: Yes
- Routing: Yes

Verified operations:

- Inclusion
- Exclusion
- Device enumeration
- Device information
- ON
- OFF
- Status verification

## Other Devices

Other standards-compliant Z-Wave devices may work
but have not yet been verified.

This list contains only tested hardware.

## UltraPro ZWN4017

- Manufacturer: Jasco / UltraPro
- Manufacturer ID: 0x0063
- Product Type: 0x4952
- Product ID: 0x3534
- Listening: Yes
- Routing: Yes

Verified operations:

- Inclusion: PASS
- Device information: PASS
- ON: PASS
- ON status verification: PASS
- OFF: PASS
- OFF status verification: PASS
- Exclusion: Not yet tested

## Version 1.1 Controller Test Results

| Feature | Zooz ZST39 | SONOFF Dongle-PZG23 |
|---|---|---|
| Controller query | PASS | PASS |
| Firmware discovery | PASS | PASS |
| Protocol version discovery | PASS | PASS |
| Serial API discovery | PASS | PASS |
| RF region discovery | PASS | PASS |
| Device inclusion | PASS | PASS |
| Device query | PASS | PASS |
| Numeric ON/OFF control | PASS | PASS |
| Alias ON/OFF control | PASS | PASS |
| Live status verification | PASS | PASS |
| Persistent aliases | PASS | PASS |
| Alias listing and removal | PASS | PASS |
| Alias display in queries | PASS | PASS |
| Network-specific alias isolation | PASS | PASS |

## Observed Controller Firmware

| Information | Zooz ZST39 | SONOFF Dongle-PZG23 |
|---|---|---|
| Firmware version | 1.70 | 7.23 |
| Protocol version | 7.24.2 | 7.23.1 |
| Serial API version | 10 | 10 |
| RF region | US_LR (0x09) | US (0x01) |
| Controller library type | Bridge | Bridge |

These are the firmware versions and settings observed during
testing, not mandatory firmware requirements.

## Version 1.1 Switch Testing

The Minoston MP31Z and UltraPro ZWN4017 have been tested
using numeric addressing, alias-based addressing,
device queries and verified binary switch status.

Two Minoston MP31Z switches were successfully tested
with the Zooz controller during regression testing.

The SONOFF controller was successfully tested with
three registered switches.

## Testing Limitations

- Actual RF region changes using the integrated region
  command have not been hardware-tested.
- Automatic alias cleanup passed all simulated tests.
- Physical exclusion with automatic alias cleanup
  has not been regression-tested.
- Secure S2 inclusion is not currently supported.
- Long Range device inclusion has not been verified.
- Version 1.1 hardware testing was performed on Raspberry Pi 2.
- Full version 1.1 testing on Slackware remains pending.

