Suska IV-B Connectors
---
description: Connectors, buttons, LEDs and switches of the Suska-IV-B
status: 200
order: 20
---
The Suska-IV-B is a Falcon-compatible board with a Cyclone 10 FPGA and 64 MB of SDRAM. The names below come from the component placement plan *Suska-IV-B Series-2025.2, Cyclone Edition*.

## Outside

| Connector | Notes |
|---|---|
| USB Power (USB-C) | 5 V supply, less than 500 mA; a power supply of 1.5 A or more is recommended |
| DVI-Video | monitor connector |
| Joystick | 9-pin (D-sub) |
| USB (2×, labelled *Keyboard* and *Mouse*) | USB keyboard and mouse via the Lightning drivers on the supplied SD card |
| Line-Out | 3.5 mm jack |
| SD-Card | full-size SD card as the Atari's hard disk, see [two SD slots](#two-sd-slots) |
| Config switches 1–10 | reachable from outside through the **sys config** opening, see below |

The front and rear panels are made of plastic so that a built-in Pico W can transmit.

### Two SD slots

The IV-B has **two card slots** that work completely separately:

| Slot | Where | Who accesses it | Purpose | Format |
|---|---|---|---|---|
| **SD-Card** | component side, labelled "SD-Card", full-size SD card | only the Atari | hard disk from which TOS or EmuTOS boots | Atari hard disk, e.g. an image created with Hatari |
| **AVR µSD slot** | solder side, unlabelled, microSD | only the [FPGA shell](?p=Dokumentation/fpga-shell) (AVR) | `.rbf` cores and TOS images for flashing, [`init.txt`](?p=Dokumentation/fpga-shell#4-automatically-at-start-up-init-txt) | normal FAT16 or FAT32 |

The two slots cannot see each other. The shell has no access to the hard disk in the SD-Card slot, and the Atari has no access to the files in the AVR µSD slot. That is why an image created with Hatari works fine as a hard disk, while the microSD card for the shell has to be formatted in the normal way.

Because the AVR µSD slot is on the solder side and has no label, it does not appear in the placement plan of the top side.

## Inside

To reach the internal connectors (e.g. for flashing), you have to open the case: remove the rear panel, unscrew the knurled nut on the audio jack and pull the board out towards the back.

| Connector | Notes |
|---|---|
| AVR-Debug (3-pin) | UART of the [FPGA shell](?p=Dokumentation/fpga-shell), 38400 baud, e.g. with the [download adapter](?p=Suska_IV-B/zubehoer#download-adapter) |
| AVR-ISP (6-pin) | flash the firmware of the system controller |
| AVR-JTAG (10-pin) | **not usable**, JTAG is disabled in the fuses |
| Active Serial (10-pin) | USB-Blaster, `.pof` into the config flash |
| JTAG (10-pin) | USB-Blaster, `.sof` directly into the FPGA |
| UART_MFP, UART_SCC (3-pin each) | the Atari's serial ports (MFP and SCC) |
| PS/2 Option | for the [PS/2 option](?p=Suska_IV-B/zubehoer#ps-2-option) (accessory) |
| Extension | for the [extension board](?p=Suska_IV-B/zubehoer#extension-board) (accessory) |
| Pico WIFI (Micro-USB) | internal Wi-Fi with a [picoWifi module](?p=Suska_IV-B/zubehoer#wi-fi) |
| Battery | button cell Renata 364, Varta 364 or compatible, for the clock |

The USB chip (ISP1164) has a root hub with 4 ports. Three of them are brought out: two at the rear, one inside for the picoWifi. With the original Lightning drivers only the two rear ports work, while the drivers on the supplied SD card support all of them.

How to flash the firmware, the core and TOS is described under [Flashing the Suska IV-B](?p=Suska_IV-B/flashen).

## Buttons

| Button | Function |
|---|---|
| right button (PWR/RES) | hold for about 2 s: switch on or off; short press: reset of the Falcon |
| button with the short actuator (SYSRES) | reset of the FPGA, not needed in normal operation |

## LEDs (from core 2K25B)

| LED | Meaning |
|---|---|
| Green | blinks when the SD card is inserted (slow = SDSC, medium = SDHC, fast = SDXC), then steady = ready |
| Red | SD card access. If it blinks alternately with green, there is an access error. |
| Blue | error in the IP core (PLL does not lock) |
| Yellow | power indicator |

On older cores the colours are swapped: blue ↔ green and yellow ↔ red.

## Config switches (1–10)

The switches are behind the **sys config** opening in the case. You do not have to open the case to change them, a small screwdriver or toothpick is enough.

| Switch | Function |
|---|---|
| 1–2 | monitor: `10` = VGA, `01` = RGB, `00` = monochrome (SM124). Only on the IV-B with VGA output. On the IV-B with HDMI/DVI output, the switches have no function from core 2K26A on, the core always sets VGA there. |
| 3–6 | TOS slot in binary (switch 3 = MSB, switch 6 = LSB), 16 slots of 512 KB |
| 7 | ON = 68K30 caches off |
| 8 | ON = 68K30 MMU off |
| 9 | ON = 48 MB ALTRAM on |
| 10 | reserved |

## Sources

* [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/Readme.md`, `001_a_first_time_attachment_to_suska-iv-b.md`, `014_howto-usb-subsystem.md`, `015_howto-wifi.md`, placement plan `Suska-IV-B Series-Cyclone-2025_Toplabels.pdf`
