# ZWaveCLI 1.0 - Supported Devices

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
