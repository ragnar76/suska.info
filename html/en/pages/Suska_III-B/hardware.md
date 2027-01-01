Suska III-B Hardware
---
description: Design and components of the Suska-III-B
status: 200
order: 10
hinweis: There is no detailed manual for the III-B. This page sums up what is known from readmes, core files and emails. Additions are welcome!
---
<!-- Bildquelle: Foto aus dem Inventronik-Webshop (https://shop.inventronik.de/).
     Vorläufig übernommen, bis eigene Fotos vorliegen. -->
<figure class="page-figure page-figure-side">
<img src="assets/images/suska3b_proto.jpg" width="400" height="450" loading="lazy" title="Prototype of the Suska-III-B" alt="Green circuit board seen from above. In the middle a large square chip labelled Altera Cyclone III. At the top two 9-pin D-sub connectors, two box headers and a USB socket. On the left a coin cell, and at the bottom left an SD card slot with a 2 GB card inserted. At the bottom a red DIP switch block, an audio jack and clear LEDs.">
<figcaption>Prototype of the Suska-III-B · Photo: Inventronik</figcaption>
</figure>

The Suska-III-B is a compact, cheaper variant of the Suska-III series, available since autumn 2020. It recreates an **Atari STE**. Unlike on the III-C, a single microcontroller handles all auxiliary tasks here, and the hard disk is on the SD card via the **Gigafile** (ACSI to SD).

## Key data

| | |
|---|---|
| FPGA | Altera Cyclone III, **EP3C25** |
| System controller | ATmega644, 8 MHz |
| ALTRAM | 16 MB |
| TOS flash | 8 MB, 16 slots of 512 KB |
| SD card | one SD slot (full size) on the AVR, for the hard disk (Gigafile) and the FPGA shell at the same time |
| FPGA shell | only reachable at power-on |

Further components according to the core: SDRAM, video DAC, audio DAC via SPI and the DS1392 real-time clock (as on the III-C).

## The system controller

On the III-B, the [FPGA shell](?p=Dokumentation/fpga-shell) is **mandatory**. The AVR

* switches the board on and off,
* loads the FPGA,
* handles the PS/2 keyboard, mouse and the joystick,
* provides the SD card as a hard disk and
* flashes the core and TOS from the SD card.

The firmware is installed at the factory. On the III-B, the shell shares the serial line with the keyboard, so you have to "hold" it with a key press at power-on.

## Cores

The data CD (January 2022) contains cores of version **2K21A** for three CPUs, each with and without floppy emulation:

| Core | Notes |
|---|---|
| STE 68K00 | installed at the factory |
| STE 68K10 | selects the CPU mode by the TOS address (0xFC.. = 68000, 0xE0.. = 68010) |
| STE 68K30L | 68030 without MMU, the maximum for the B board |

The FPGA of the B board is too small for a Falcon core. Cores **without** floppy emulation are recommended, see [Tips](?p=Suska_III-B/tipps).

## Documents

* Suska-III-B data CD (January 2022): readme, user guide, cores, TOS collection and SD card image
* *Suska-III-B setup procedure* (Inventronik, 2016)
* Firmware: [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware)
* Cores and release notes: [experiment-s.de](http://www.experiment-s.de/en/download/)
