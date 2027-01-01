Suska IV-B Hardware
---
description: Design and components of the Suska-IV-B
status: 200
order: 10
---
The Suska-IV-B is the newest board of the series, presented in August 2025 by Wolfgang Förster (Inventronik). It recreates an **Atari Falcon**. It comes in a small case and is powered via USB-C. There is deliberately no detailed manual, because core and firmware are constantly evolving. Instead, there are short howtos in the repository [{SUSKA4}](https://github.com/{SUSKA4}).

## Key data

| | |
|---|---|
| FPGA | Intel/Altera **Cyclone 10 LP** |
| RAM | SDRAM, 32 bits wide, 512 Mbit (64 MB): 14 MB ST RAM plus 48 MB ALTRAM |
| TOS flash | 8 MB, 16 slots of 512 KB (selected with config switches 3–6) |
| System controller | ATmega649, 16 MHz, with the [FPGA shell](?p=Dokumentation/fpga-shell) |
| USB | ISP1164 with 4-port root hub, Lightning-compatible |
| Wi-Fi | optional via an internal picoWifi (Raspberry Pi Pico W) |
| Video | DVI/HDMI (IV-BH); according to the release notes there is also a variant with VGA output (IV-BV) |
| Clock | battery-backed, button cell Renata/Varta 364 |
| Power supply | 5 V via USB-C, less than 500 mA; a power supply of 1.5 A or more is recommended |

## The core

The Falcon core contains CPU, Blitter, MCU, DMA, Shifter/Videl, GLUE, MFP, sound, ACIA and RTC. The CPU is a **68030 (WF68K30)** with caches and MMU, both of which can be turned off with config switches. The core works with a central 16 MHz system clock from which all other clocks are derived.

A current Falcon core and EmuTOS are installed at the factory. Important core versions:

| Core | Change |
|---|---|
| 2K25B (24 December 2025) | front LED colours swapped (green ↔ blue, red ↔ yellow) |
| 20260409 | single TOS slots can be replaced (`f-erase <slot>`), boots from SCSI instead of ACSI |
| 2K26A (20 June 2026) | PS/2 devices no longer freeze the menus when the Blitter is enabled; config switches 1–2 have no function with HDMI/DVI |

The cores are available as `.rbf`, `.pof` and `.sof` in the repository under `Configware/`. How to install them is described under [Flashing the Suska IV-B](?p=Suska_IV-B/flashen).

An STE core only exists in rudimentary form. TOS 1.x and 2.x therefore do not currently make sense on the IV-B. According to the release notes, the STE cores may not work properly with HDMI, because HDMI requires a minimum resolution.

The IV-B is Wolfgang's test platform. Its Cyclone 10 has around 80,000 logic elements, enough space for all ST, TT and Falcon machines. The Falcon core with 32-bit bus, ALTRAM, SCSI Gigafile, USB and Wi-Fi takes the place of the TT. A port to FPGAs from Efinix (Trion) can be compiled but does not run yet.

### Licence

The IV-B core is **not completely open source**. The ST/STE components (e.g. GLUE, MCU, Shifter, Blitter, MFP, sound chip) and the CPUs 68K00, 68K10 and 68K30L are freely licensed. The Falcon components Videl, Combel and Falcon DMA, the SCC, the Gigafile and the full 68030 with MMU and caches, on the other hand, belong to Inventronik. The 68030 is only available in the ready-made cores.

## Accessories

Inventronik offers matching extensions. All details are on the [Accessories](?p=Suska_IV-B/zubehoer) page.

* **Extension board** for the extension connector: MIDI, printer, Falcon game ports, second joystick
* **PS/2 option** for a PS/2 keyboard and mouse
* **Download adapter** (USB serial) for the FPGA shell
* **Wi-Fi module** (Raspberry Pi Pico W with picoWifi)

## Documents

* [{SUSKA4}](https://github.com/{SUSKA4}): howtos (`Documents/`), firmware, cores, TOS collections and HD images
* Circuit diagram and placement plans: `Documents/Suska-IV-B Series-Cyclone-2025.2_*.pdf` in the same repository
* Downloads: [experiment-s.de](http://www.experiment-s.de/en/download/), shop: [shop.inventronik.de](https://shop.inventronik.de/)
