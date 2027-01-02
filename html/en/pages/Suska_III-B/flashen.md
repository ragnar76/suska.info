Suska III-B Flashing
---
description: Flashing the AVR firmware, FPGA core and TOS on the Suska-III-B
status: 200
order: 30
os: linux
siehe: Dokumentation/avr_flashen, Dokumentation/fpga-shell, Dokumentation/quartus_flashen
---
This guide describes how to install the AVR firmware, the FPGA core and the TOS images on the Suska-III-B.

## Overview

| What | Where it is stored | Tool |
|---|---|---|
| AVR firmware (FPGA shell) | system controller (ATmega644) | AVR ISP programmer + avrdude |
| FPGA core | config flash | FPGA shell (`.rbf`) or ByteBlaster (`.pof`/`.sof`) |
| TOS | TOS flash (16 slots of 512 KB) | FPGA shell (`f-*` commands) |

On the III-B, the FPGA shell is **mandatory**. The system controller switches the board on, initialises the FPGA, handles the PS/2 keyboard and mouse, and flashes the config and TOS flash. The firmware is installed at the factory.

The source code and binaries of the firmware are in the repository [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware), in the directory `bin/`.

## Tools required

- USB serial adapter (UART), e.g. the [download adapter](?p=Suska_III-B/zubehoer#download-adapter)
- SD card, FAT16 or FAT32, max. 32 GB, for the SD slot (full size); the same card also serves as the hard disk
- terminal program set to **38400 baud, 8N1**, local echo on
- for the AVR firmware: AVR ISP programmer (e.g. AVRISP mkII) and avrdude
- optional: ByteBlaster / USB-Blaster with Quartus: **Quartus II 13.0** (Cyclone III)

## 1. Connecting to the FPGA shell

The FPGA shell is on the **3-pin UART connector**.

On the **Suska-III-B** this connector shares its lines with the keyboard. The shell therefore does not run all the time:

1. Connect and open the terminal **before** switching on.
2. Switch on the board.
3. As soon as the shell prompts you, **quickly press a key**. The board then stays in the shell.
4. `reset` followed by `#` starts the board normally again. When the board is switched off, `#` switches it on.

Older B firmware only booted with a PS/2 keyboard and mouse connected. Since 2022 there has been a firmware that fixes this.

About the shell commands:
- `reset` switches the system off.
- The `#` key switches it back on.
- A file called `init.txt` on the SD card is run automatically at power-on.

## 2. Flashing the AVR firmware

This is only necessary if the firmware is missing or needs updating. The AVR ISP programmer goes onto the **ISP_SYSCTRL** connector. **No SD card may be inserted while flashing**, because ISP and the SD card share the lines. As long as the programmer is connected, the SD card or hard disk cannot be accessed either.

> **Brand-new AVR:** An AVR with factory settings runs at 1 MHz. In that case also pass `-B 10`, so that avrdude lowers the SPI clock to about 100 kHz. With the Suska fuses, the AVR runs at 8 or 16 MHz and `-B 10` is no longer needed. On a new AVR, set the fuses first.

### Suska-III-B (ATmega644, 8 MHz)

```
avrdude -c avrispmkII -p m644 -P usb -U f:w:bin/suska-iii-b/system-b.hex
```

| Lock | LFuse | HFuse | EFuse |
|---|---|---|---|
| `0x3F` | `0xE7` | `0xD9` | `0xFF` |

The 2016 setup procedure gives HFuse `0xC9` as an alternative. With that, the watchdog is always active (WDTON).

### Checking or setting the fuses

In avrdude's terminal mode (`-t`):

```
avrdude -c avrispmkII -p m644 -P usb -t
avrdude> r lfuse
avrdude> r hfuse
avrdude> r efuse
avrdude> w lf 0 0xe7      # only if different, values from the table
avrdude> w hf 0 0xd9
avrdude> w ef 0 0xff
avrdude> quit
```

## 3. Flashing the FPGA core

### Option A: via the FPGA shell (`.rbf`)

1. Copy the `.rbf` file to the SD card and insert the card into the SD slot.
2. In the shell:
   ```
   ls                    # file present?
   as-read backup.rbf    # back up the current core
   as-write <core>.rbf   # write the new core
   reset                 # switch the board off
   #                     # switch the board on
   ```

If `info` then shows "Unknown Core", another cold start helps. In that case the AVR side was not yet in sync after programming.

### Option B: with ByteBlaster and Quartus

| File | Connector | Effect |
|---|---|---|
| `.pof` | Active Serial | permanently in the config flash |
| `.sof` | JTAG | directly into the FPGA, only until the next power-off |

In the Quartus Programmer, select the matching mode (Active Serial or JTAG) and tick **"Program/Configure"**.

The data CD of January 2022 contains the B cores of version 2K21A as `.pof` and `.sof`, for 68K00, 68K10 and 68K30L, each with and without floppy (e.g. `SUSKA-III-B-68K00-noFloppy-2K21A.pof`).

> **Tip:** The cores with floppy emulation are unreliable on the B board. A core **without** floppy is the better choice. With the floppy enabled, you have to press `C` once after every cold start to boot from the hard disk.

## 4. Flashing TOS

The shell has access to the **entire** TOS flash. You therefore write a single file that contains up to 16 TOS images of 512 KB each, one after the other: the so-called TOS collection.

1. Copy the collection (e.g. `tosfile.img`) to the SD card and insert the card into the SD slot.
2. Erase the flash:
   ```
   f-erase
   ```
3. Write the collection starting at address 0:
   ```
   f-write 0 tosfile.img
   ```

Individual slots cannot be overwritten. To change something, erase everything and write the collection again.

You build your own collection by joining 16 images of 512 KB each. Empty slots are filled with an empty 512 KB file. The details, including padding and checking, are under [Creating TOS images](?p=Dokumentation/tos_images):

```
cat kos104de.img tos100de.img tos104de.img ... etoscli.img > tosfile.img
```

### Layout of the standard TOS collection

The layout has changed between versions. What counts is the text file that belongs to the collection in question. The table shows the current state from the suska4 repository. The data CD of 2022, for example, still had `etos101` at 1000, nothing at 1001 and `etoscli-k30` at 1011.

| Switches 3–6 | TOS | Offset |
|---|---|---|
| 0000 | kos104de | 0x000000 |
| 0001 | tos100de | 0x080000 |
| 0010 | tos104de | 0x100000 |
| 0011 | tos104uk | 0x180000 |
| 0100 | tos206de | 0x200000 |
| 0101 | tos206uk | 0x280000 |
| 0110 | tos306bf | 0x300000 |
| 0111 | tos404bf | 0x380000 |
| 1000 | etos130 | 0x400000 |
| 1001 | tos404bf-68k30l | 0x480000 |
| 1010 | tos404 | 0x500000 |
| 1011 | empty | 0x580000 |
| 1100 | empty | 0x600000 |
| 1101 | etoscurr | 0x680000 |
| 1110 | etosdebug | 0x700000 |
| 1111 | etoscli | 0x780000 |

The slots `0111`, `1001`, `1010` (TOS 4.04) and `1110` (etosdebug) cannot be used on the III-B. TOS 4.04 needs a Falcon core, and the FPGA of the III-B is too small for that.

## 5. Config switches of the B board

Switch 1 is the leftmost. The switches pull to ground, so: **On = 0, Off = 1**.

**Switches 1–2: video mode**

| Level 1–2 | Mode |
|---|---|
| 11 | RGB colour monitor (15 kHz @ 50 Hz) |
| 10 | VGA colour monitor (31 kHz @ 50 Hz) |
| 01 | 72 Hz compatible modes (35 kHz) |
| 00 | monochrome or VGA monochrome |

This assignment applies to the current cores. At the end of 2021, Wolfgang rearranged the config switches so that they are the same for the STE and Falcon cores. Older cores still use the old assignment from the readme of the data CD (November 2020): 11 reserved, 10 = 320×200×4 at 72 Hz, 01 = 320×200×4 at 50/60 Hz, 00 = multisync 72 Hz monochrome.

**Buttons:** A short press of the long button switches the board on and off. The short button triggers a system reset.

**Switches 3–6: TOS slot**

Switches 3–6 select the TOS slot in binary. Switch 3 is the most significant bit (MSB), switch 6 the least significant (LSB).

Example: Off, Off, On, Off gives `1101`, i.e. **etoscurr**.

Other peculiarities of the B board:
- **68000/68010:** With the 68k10 core, the mode is selected by the address. A TOS at 0xFC0000 runs as a 68000, one at 0xE00000 as a 68010.
- **ALTRAM** is only enabled in the upper slots. According to the source code, the switch setting must be greater than `1010`. EmuTOS then shows 14 MB RAM and 16 MB ALTRAM.

## 6. Testing TOS without flashing (Shadow TOS)

A TOS can also be loaded into the RAM behind the ROM, without changing the flash. It stays active until you switch the board off.

1. Copy the folders `SHADOW`, `CART` and `TOS` from the Suska HD image to `C:\`.
2. Start one of the `SH-*.PRG` programs in `C:\SHADOW`. `SH-ETCUR.PRG`, for example, loads a current EmuTOS that also works with HDRUTIL.
3. To get back to the flashed TOS, use `COLDROM.PRG` or switch off and on again.

`TESTTOS.PRG` lets you test your own image `C:\TESTTOS.IMG`.

## Sources

- [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/005_firmware-readme.md`, `006_firmware-userguide.md`, `012_shadow_ram.md`
- Emails (2022, 2024)
- Suska-III-B setup procedure, Rev. 1.0 (Inventronik, 2016): fuses, `-B 10`
- Suska-III-B data CD (January 2022): `readme.txt`, `userguide.txt`, `tos_suska-iii-b_bf.txt`, cores 2K21A
