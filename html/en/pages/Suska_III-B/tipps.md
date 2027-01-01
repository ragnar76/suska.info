Suska III-B Tips
---
description: Tips, tricks and known problems of the Suska-III-B
status: 200
order: 40
---
Most of these tips come from emails (2022 and 2024).

## Turning off the floppy emulation

The cores with floppy emulation are **very unreliable** on the B board. Typical symptoms:

* Drive A: appears empty.
* The hard disk does not work.
* Two LEDs blink alternately.

A core **without floppy** is strongly recommended (files with `noFloppy` in the name, e.g. `SUSKA-III-B-68K00-noFloppy-2K21A.pof`). Wolfgang's official releases have the floppy enabled.

## Booting from C:

* EmuTOS ignores the boot sector of the hard disk but reads the boot sector of the floppy. With floppy emulation enabled, press **`C`** during the start screen. This is needed once per cold start, warm starts then boot from C.
* A core without floppy is simpler.
* If the message "Das Ausgabe-Gerät empfängt keine Daten" (the output device is not receiving data) appears after `C`, really switch the board off so that the RAM is empty and TOS does a cold start. A core without floppy helps here too (an assumption, not a confirmed solution).

## SD card and HD image

* **Leave the last 16 MB of the SD card free.** That is where the two emulated floppies of 8 MB each live. HDDRIVER recognises the Gigafile of the B board and does not offer this area, even with a core without floppy.
* If you partition an image across the whole card in Hatari, you overwrite this area. So make images at least 16 MB smaller than the card. Or partition on the board and continue working on the image in Hatari afterwards.
* The supplied SD card boots directly from C:. The C partition is compatible with TOS and Windows, so you can exchange data on a PC. If the card fails, restore it from `Suska-III-B-Drive-C.img` on the data CD, e.g. with `dd`.
* HDRUTIL under EmuTOS: older EmuTOS versions needed HDDRIVER for it. A current EmuTOS can do it by itself, or start `C:\SHADOW\SH-ETCUR.PRG`.

## TOS and ALTRAM

* **ALTRAM** (16 MB) is only available in the upper TOS slots. Sources disagree on which slot it starts from (documentation: above `1000`, source code: above `0101`). Practical test: EmuTOS must show 14 MB RAM and 16 MB ALTRAM.
* **TOS 2.06 with ALTRAM** needs a small program in the AUTO folder.
* **68K10 core:** The CPU mode is selected by the address. A TOS at 0xFC0000 always runs as a 68000, one at 0xE00000 as a 68010. That is why EmuTOS reports a 68010.
* **TOS 3.06** with HDDRIVER on the 68K30L core: use the patched `tos306bf`. For FreeMiNT, EmuTOS is better: stable, with ALTRAM and without HDDRIVER.
* Since core 2K23B (December 2023), the core detects the ROM size automatically, so any TOS can go in any slot.

### Building your own TOS collection

Each slot must be exactly 512 KB, 16 slots in total (8 MB). How to pad and join images is described under [Creating TOS images](?p=Dokumentation/tos_images). How to flash the collection is described under [Flashing the Suska III-B](?p=Suska_III-B/flashen).

## FPGA shell

* On the III-B the shell does not run all the time. Connect the terminal, switch on and **quickly press a key** when the shell prompts you.
* `reset` followed by `#` starts the board normally. When the board is switched off, `#` switches it on.
* Older B firmware only booted with a PS/2 keyboard and mouse connected. Newer firmware fixes this.
* If `info` reports "Unknown Core" after flashing, a cold start helps.
* Flashing takes time: the SD card is connected via software SPI, and the AVR on the B board runs at only 8 MHz.

## Limits of the B board

* The FPGA is too small for a Falcon core. STE with 68K30L is the maximum.
* Only 16 MB of ALTRAM, hard disk only via the Gigafile (no IDE).
* The joystick is connected to the keyboard AVR, there are no enhanced joystick ports.
* The III-C or IV-B board is generally the better choice.

See also the [general tips for all Suskas](?p=Dokumentation/allgemeine_tipps).
