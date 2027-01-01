General tips
---
description: Tips for all Suska boards: HD images, Shadow TOS and flashing
status: 200
order: 40
os: linux
---
These tips apply to all Suskas. Board-specific tips are under [III-C](?p=Suska_III-C/tipps), [III-B](?p=Suska_III-B/tipps) and [IV-B](?p=Suska_IV-B/tipps).

## HD images

* **One image for all:** Images created in Hatari (e.g. 480 MB) work on the Suska-C and B. On the IV-B, the image belongs in the ["SD-Card" slot](?p=Suska_IV-B/anschluesse#two-sd-slots), while the FPGA shell has its own, normally formatted microSD card in the AVR µSD slot.
* **Creating a new image** (Linux):
  ```
  dd if=/dev/zero of=hdimage.img bs=1K count=500K
  ```
  Attach the file as a hard disk in Hatari, partition it with HDDRIVER (or another driver) and fill it.
* **Partitioning:** Make it TOS- and Windows-compatible and install HDDRIVER. TOS then boots via HDDRIVER, and so does EmuTOS, because it ignores the boot sector. 32 GB cards have been used successfully.
* **Writing to an SD card:**
  ```
  dd if=hdimage.img of=/dev/sdX
  ```
* **Writing to a CF card for IDE** (Suska-III-C) with byte swapping:
  ```
  dd if=hdimage.img of=/dev/sdX conv=swab
  ```
  To move a CF card from the Suska-C to SD: first read from the CF with `conv=swab`, then write to the SD without it.
* On the B board, **leave the last 16 MB of the card free**, see [III-B Tips](?p=Suska_III-B/tipps).

<div class="alert alert-danger" role="alert">
With <code>dd</code>, always double-check which device is the SD card (<code>lsblk</code>). A wrong <code>of=</code> overwrites your own hard disk!
</div>

**Bombs?** If they appear **after** HDDRIVER has loaded, the CPU or ALTRAM setting is the more likely cause. If they appear **before** that, `conv=swab` may have been forgotten for the CF image.

## Shadow TOS: trying TOS without flashing

Current cores can load a TOS from the hard disk into the RAM behind the ROM, where it survives a reset, and hide the ROM. The TOS stays active until you turn off the power. The flash stays unchanged.

1. Copy the folders `SHADOW`, `CART` and `TOS` from the Suska HD image to `C:\`.
2. Start one of the `SH-*.PRG` programs in `C:\SHADOW`, e.g. `SH-ETCUR.PRG` for a current EmuTOS.
3. To get back to the flashed TOS, use `COLDROM.PRG` or switch off and on again.

* `TESTTOS.PRG` lets you test your own image `C:\TESTTOS.IMG` (512 KB).
* This works for TOS versions at 0xE00000 (TOS 1.62, 2.0x, EmuTOS). For TOS 1.x at 0xFC0000 there was no ready-made program yet in 2023.
* ROM modules can be loaded this way too, e.g. the diagnostic cartridge. `SH-SCART.PRG` makes a module with tools available as a drive.

## Known problems

This list comes from the [2K26A release notes](http://download.experiment-s.de/Configware/2K26A/Releasenotes-2K26A.txt). Not every item is checked again after every core change, and feedback is explicitly welcome there.

**TOS**

* TOS 1.00, 1.02, 1.04 and 1.06 (perhaps also 1.62) do not boot with the CPUs 68K10, 68K30L and 68K30.
* TOS 2.06 does not boot when ALTRAM is enabled.
* TOS 4.04 may not run properly if the NVRAM data is corrupt. The tool `BOOTCONF` sets up the NVRAM again.

**EmuTOS**

* With 48 MB ALTRAM, the Blitter cannot be selected. `etoscurr` is the EmuTOS with ALTRAM and Blitter support.
* The virtual floppy does not fully work with EmuTOS: formatting and reading work, writing may fail.

**Programs**

* FRNTBNCH shows a black screen when ALTRAM is turned off.
* GFA-Basic does not work in all resolutions.
* Templemon does not work with the caches enabled.

Board-specific problems are listed in the tips for each board.

## Flashing

* It is almost impossible to **brick** a Suska: as long as the FPGA shell is running, you can always write a new core. In the worst case, you write a working image with the USB-Blaster.
* **Test first, then flash:** A `.sof` via JTAG loads a core into the FPGA only until you switch off, the config flash is not touched.
* **If a core does not start properly**, disconnect the board completely from power and wait one minute.
* Flashing via the shell takes a while: the SD card is connected via software SPI. There is no flash program on the Atari side.

Guides: [Flashing the AVR](?p=Dokumentation/avr_flashen), [FPGA shell](?p=Dokumentation/fpga-shell), [Quartus](?p=Dokumentation/quartus_flashen).

## Downloads and sources

* Wolfgang's cores, sources and release notes: [experiment-s.de](http://www.experiment-s.de/en/download/)
* Firmware, cores, TOS images and documentation for the IV-B: [{SUSKA4}](https://github.com/{SUSKA4}), firmware for all boards: [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware)
* **Licences:** The ST/STE components (GLUE, MCU, Shifter, DMA, Blitter, MFP, floppy controller, sound chip and others) are under the LGPL 2.1. The CPUs 68K00 (Apache 2.0), 68K10 and 68K30L (CERN OHL 1.2) are also free. Not free are the Falcon components (Videl, Combel, Falcon DMA), the SCC, the TT funnel, the Gigafile and the full 68030 with MMU and caches. Some of their sources are included (the Gigafile since 2K26A), but all rights belong to Inventronik. The 68030 is only available in the ready-made cores.

<div class="alert alert-secondary" role="alert">
The Suskas are boards for tinkerers. If you simply want an Atari that is as complete as possible, MiST(er) or Apollo will serve you better. If you enjoy getting your hands dirty, a Suska is great fun.
</div>
