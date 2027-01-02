Suska III-B Connectors
---
description: Connectors, buttons and switches of the Suska-III-B
status: 200
order: 20
hinweis: Unlike the III-C, the III-B has no manual. This page sums up what is known from emails, readmes and the firmware repository. Additions and photos are welcome!
---
The Suska-III-B is a compact STE-compatible board with a Cyclone III FPGA (EP3C25).

## Known connectors

| Connector | Notes |
|---|---|
| Video | VGA or RGB, mode set with config switches 1–2 |
| PS/2 keyboard and mouse | via the system controller (AVR) |
| Joystick | connected to the keyboard AVR, **no** enhanced joystick ports as on the III-C |
| SD card (full size) | the only card slot, connected to the system controller: hard disk (Gigafile) and files for the FPGA shell on the same card |
| UART (3-pin) | debug connector of the [FPGA shell](?p=Dokumentation/fpga-shell), 38400 baud, for a USB TTL adapter such as the [download adapter](?p=Suska_III-B/zubehoer#download-adapter). Shared with the keyboard. The label on the board is hidden by a component. |
| ISP_SYSCTRL | ISP of the system controller (ATmega644): flash the firmware with an AVR ISP programmer |
| Active Serial | USB-Blaster or ByteBlaster, `.pof` permanently into the config flash |
| JTAG | USB-Blaster or ByteBlaster, `.sof` directly into the FPGA |

No SD card may be inserted while flashing via ISP, because ISP and the SD card use the same lines. How to flash is described under [Flashing the Suska III-B](?p=Suska_III-B/flashen).

## Buttons

| Button | Function |
|---|---|
| long button, short press | switch on or off |
| short button, short press | system reset (normally not needed) |

In the FPGA shell, `reset` switches the board off and the `#` key in the terminal switches it back on.

## Config switches 1–6

Switch 1 is the leftmost. The switches pull to ground, so: **On = 0, Off = 1**.

**Switches 1–2: video mode**

| Level 1–2 | Mode |
|---|---|
| 11 | RGB colour monitor (15 kHz @ 50 Hz) |
| 10 | VGA colour monitor (31 kHz @ 50 Hz) |
| 01 | 72 Hz compatible modes (35 kHz) |
| 00 | monochrome or VGA monochrome |

Careful: the codes differ from the III-C! This assignment applies to the current cores. The config switches were rearranged at the end of 2021, and older cores (data CD, 2020) still use a different assignment, see [Flashing](?p=Suska_III-B/flashen#5-config-switches-of-the-b-board).

**Switches 3–6: TOS slot**

Binary, switch 3 = MSB, switch 6 = LSB, so 16 slots of 512 KB each. Example: Off, Off, On, Off = `1101` = etoscurr. The layout of the standard collection is listed under [Flashing the Suska III-B](?p=Suska_III-B/flashen).

## Sources

* Readme of the Suska-III-B data CD (Wolfgang, 2020)
* [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/005_firmware-readme.md`, `006_firmware-userguide.md`
* Emails (2022, 2024)
