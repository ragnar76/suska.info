Suska III-C Flashing
---
description: Flashing the AVR firmware, FPGA core and TOS on the Suska-III-C
status: 200
order: 30
os: linux
siehe: Dokumentation/avr_flashen, Dokumentation/fpga-shell, Dokumentation/quartus_flashen
---
This guide describes how to install the AVR firmware, the FPGA core and the TOS images on the Suska-III-C.

## Overview

There are three things you can flash on the Suska-III-C:

| What | Where it is stored | Tool |
|---|---|---|
| AVR firmware (FPGA shell) | SDC AVR (ATmega644) | AVR ISP programmer + avrdude |
| FPGA core | config flash (EPCS16) | FPGA shell (`.rbf`) or ByteBlaster (`.pof`/`.sof`) |
| TOS | TOS flash (4 MB, 8 slots) | FPGA shell (`f-*` commands) |

There are three AVRs on the board:

| Controller | Chip | Lock | LFuse | HFuse | EFuse |
|---|---|---|---|---|---|
| System controller | ATmega16, 8 MHz | `0x3F` | `0xFF` | `0xDF` | – |
| PS/2 controller | ATmega16, 4 MHz | `0x3F` | `0xDF` | `0x45` | – |
| **SD card controller (SDC AVR)** | ATmega644, 16 MHz | `0x3F` | `0xE0` | `0xD4` | `0xFF` |

This guide only covers the SDC AVR. The system and PS/2 controllers run the legacy firmware (folder `suska-bc-legacy` in the repository [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware)) and normally do not need to be touched.

On the Suska-III-C, the FPGA shell is **optional**. The system controller takes care of power-on and FPGA initialisation. But with the FPGA shell on the SDC AVR, you can conveniently flash cores and TOS from the SD card, entirely without Quartus. From the factory, there is often **nothing** on the SDC AVR.

### Programming and debug connectors

| Connector | Label | Purpose |
|---|---|---|
| X42 | ISP_SDC | ISP of the SDC AVR (IC37) |
| X43 | SDC_DEBUG | UART of the SDC AVR, this is where the FPGA shell runs (pin 1 TxD, 2 RxD, 3 GND) |
| X46 | ISP_SYSCTRL | ISP of the system controller (IC39) |
| X47 | SYSCTRL_DEBUG | UART of the system controller (pin 1 TxD, 2 RxD, 3 GND) |
| X38 | ISP_PS2 | ISP of the PS/2 controller (IC36) |
| X3 | ASISP | Active Serial (ByteBlaster/USB-Blaster, `.pof`) |
| – | JTAG | to the left of ASISP (ByteBlaster/USB-Blaster, `.sof`) |

Mind the polarity of the ISP cable: pin 1 is marked red on the ribbon cable.

## Tools required

- USB serial adapter (UART), e.g. the [download adapter](?p=Suska_III-C/zubehoer#download-adapter) or one of the kind used with Raspberry Pis
- AVR ISP programmer (e.g. AVRISP mkII or a compatible clone), only for the AVR firmware
- optional: Altera ByteBlaster / USB-Blaster with **Quartus 13.0**. From 13.1 on, the FPGA of this board is no longer supported.
- SD card, FAT16 or FAT32, **max. 32 GB**. Long file names are allowed.
- terminal program, e.g. minicom (Linux/macOS) or Tera Term (Windows)

## 1. Checking whether the SDC AVR already has firmware

1. Connect the UART adapter to **SDC_DEBUG (X43)**. If the adapter has a voltage switch, set it to **5 V**.
2. Set up the terminal: **38400 baud, 8N1**, no hardware handshake, local echo on.
3. Switch on the board. Connect the adapter beforehand, otherwise you will not see the start message.

If the firmware is running, something like this appears:

```
** UART-Init done **
** Button Init done **
** Init done **
BOOTAVR: SDC or FBOOT
ATMEGA-Version: 20211009
...
*** Suska-III-C FPGA-Shell ***
fpga-shell:>
```

If nothing appears, press Return once. If there is still no prompt, the firmware has to be flashed (section 2). A first hint without any tools: if solder jumper **SJ9** is open, there is most likely no firmware installed (see Troubleshooting at the end).

## 2. Flashing the AVR firmware (SDC AVR)

> **Important:** The ISP connector and the SD card use the same pins. **No SD card may be inserted** while flashing.

Connect the ISP programmer to **ISP_SDC**. The pinout of the 6-pin and 10-pin ISP connectors can be found in the article [AVR In System Programmer](https://www.mikrocontroller.net/articles/AVR_In_System_Programmer) on mikrocontroller.net (in German).

With `-c` you specify your own programmer type. `avrispmkII` fits most clones.

### 2.1 Checking the fuses

```
avrdude -c avrispmkII -p m644 -P usb -t
avrdude> r lfuse
avrdude> r hfuse
avrdude> r efuse
avrdude> quit
```

Expected values:

| Fuse | Value |
|---|---|
| lfuse | `0xe0` |
| hfuse | `0xd4` |
| efuse | `0xff` |

> **Brand-new AVR:** An AVR with factory settings runs at 1 MHz. In that case also pass `-B 10`, so that avrdude lowers the SPI clock to about 100 kHz. Once the fuses are set, this is no longer needed.

### 2.2 Setting the fuses (only if different)

```
avrdude -c avrispmkII -p m644 -P usb -t
avrdude> w lf 0 0xe0
avrdude> w hf 0 0xd4
avrdude> w ef 0 0xff
avrdude> quit
```

### 2.3 Flashing the firmware

```
avrdude -c avrispmkII -p m644 -P usb -U f:w:sdc-c.hex
```

The current `sdc-c.hex` is in the repository [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware) under `bin/suska-iii-C/`.

avrdude erases the chip, writes about 62 KB and then verifies them. At the end it should say `flash verified` and `Fuses OK`.

Then disconnect the ISP programmer, insert the SD card and check as in section 1 whether the prompt `fpga-shell:>` appears.

## 3. Testing the FPGA shell

Before flashing for the first time, check that everything can be reached:

```
fpga-shell:> as-getid        # detect the config flash (expected: EPCS16, 0x00200000 bytes)
fpga-shell:> f-dump 0 100    # show the beginning of the TOS flash
fpga-shell:> info            # firmware and core version
fpga-shell:> ls              # contents of the SD card
```

`help` shows all commands. If the SD card is not found, remove and reinsert it or type `reset`. `trace 3` shows additional debug output.

## 4. Flashing the FPGA core

### Option A: via the FPGA shell (`.rbf`), without Quartus

1. Copy the `.rbf` file to the SD card and insert the card.
2. Back up the current core first:
   ```
   fpga-shell:> as-read backup.rbf
   ```
3. Write the new core:
   ```
   fpga-shell:> as-write ste68k10.rbf
   ```
4. Switch the board **off and on again** so that the FPGA loads the new core.
5. Use `info` to check that the new core is shown.

This is slower than with the ByteBlaster, but you do not need Quartus. It is almost impossible to brick the board this way. In the worst case, a broken image ends up in the config flash and does not configure the FPGA. You then write a working image with the ByteBlaster.

### Option B: with ByteBlaster and Quartus 13.0

| File | Connector | Quartus mode | Effect |
|---|---|---|---|
| `.pof` | Active Serial | "Active Serial Programming" | permanently in the config flash |
| `.sof` | JTAG | "JTAG" | directly into the FPGA, only until the next power-off |

Select the file in the Quartus Programmer and tick **"Program/Configure"**, otherwise "Start" stays greyed out.

With a `.sof` you can test a core without risk, because the flash stays unchanged.

## 5. Flashing TOS

The TOS flash is a 4 MB chip with 8 slots. How to prepare images is described under [Creating TOS images](?p=Dokumentation/tos_images). The slot is selected with switches **SW1 2–4** (FLASH_OFFSET). Switch 1 is not connected.

| SW1-2 | SW1-3 | SW1-4 | Offset |
|---|---|---|---|
| Off | Off | Off | 0x000000 |
| Off | Off | On | 0x080000 |
| Off | On | Off | 0x100000 |
| Off | On | On | 0x180000 |
| On | Off | Off | 0x200000 |
| On | Off | On | 0x280000 |
| On | On | Off | 0x300000 |
| On | On | On | 0x380000 |

Important points:

- The FPGA only ever sees the slot that is currently selected.
- `f-erase` always erases the **entire** flash, i.e. all slots.
- Slots that have already been written cannot be overwritten. But empty slots can be filled later at any time.

### 5.1 Finding a free slot

For each setting of SW1 2–4:

```
fpga-shell:> f-dump 0 100
```

If only `ffff` is shown, the slot is empty. Then:

```
fpga-shell:> f-write 0 etoscurr.img
```

### 5.2 No free slot: flashing everything again

1. Copy all the TOS images you want to the SD card.
2. Run `f-erase` and wait until the flash is erased. An LED blinks in the meantime.
3. Select a slot with SW1 2–4.
4. Flash the TOS with `f-write 0 <imagefile>`.
5. Write down the switch setting and the TOS.
6. Repeat from step 3 until all TOS images are in the flash.

To back up a slot, use `f-read <offset> <length> <file>`.

### 5.3 The old way: suska-flasher via the system controller

Before the FPGA shell existed, TOS was written to the flash via the bootloader of the system controller. The user manual (Rev. 1.4) describes it like this:

1. Connect a USB UART adapter to **SYSCTRL_DEBUG (X47)**.
2. Switch the system on with **SW7**.
3. Press SW7 again and hold it, and briefly press **SW8** (core reset) while doing so.
4. Release SW7. The red boot LED blinks.
5. Within about 3 s, briefly press SW7 once more. The boot LED now blinks continuously at about 2 Hz. You can cancel with SW8.
6. On the Linux PC:
   ```
   ./suska-flasher -s -v /dev/ttyUSB0 etos512k.img       # erase the flash and write the first TOS
   ./suska-flasher -s -n -v /dev/ttyUSB0 tos100de.img    # another TOS, without erasing; select the slot on SW1 first
   ```
7. Then switch off the board and disconnect the cable.

The program `suska-flasher` is not among the documents collected here. Today, the way via the FPGA shell is easier.

## 6. Alternative without flashing: Shadow TOS

Current cores can load a TOS from the hard disk into the RAM behind the ROM, where it survives a reset, and then disable the ROM. The TOS stays active until you turn off the power. This lets you try a different TOS without changing the flash.

1. Copy the folders `SHADOW`, `CART` and `TOS` from the Suska HD image to `C:\`.
2. Start one of the `SH-*.PRG` programs in `C:\SHADOW`, e.g. `SH-ETCUR.PRG` for a current EmuTOS.
3. To get back to the flashed TOS, use `COLDROM.PRG`.

`TESTTOS.PRG` lets you test your own image `C:\TESTTOS.IMG`. Modules such as the diagnostic cartridge can be loaded in the same way.

> **Note:** On the Suska-C, it takes a long time for the RAM to lose its contents. If you want to get back to the flashed TOS by switching the board off, wait one to two minutes before switching it on again.

## Sources

- [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/005_firmware-readme.md`, `006_firmware-userguide.md`, `012_shadow_ram.md`
- Emails (2021–2024)
- Suska-III-C user manual, Rev. 1.4 (Inventronik, 2013): connectors, SW1 table, suska-flasher
- Suska-III-B setup procedure (Inventronik, 2016): `-B 10` for a brand-new AVR

## Troubleshooting

- **Solder jumper SJ9:** If it is open, the SDC AVR only gets the 4 MHz clock of the PS/2 controller. If it is closed, the FPGA supplies the clock (`SDC_AVR_CLK`, the firmware is designed for 16 MHz). An open SJ9 is a sign that there is no firmware on the SDC AVR yet. If a core does not supply this clock correctly, the SDC AVR can no longer program the config flash. In that case open SJ9 (disconnect the board from power first) or write the core with the ByteBlaster via Active Serial.

## Config switch SW4 (cores from December 2021)

Since December 2021, the assignment has been the same for all STE and Falcon cores. Switch 1 is the leftmost, On = 1.

| Switch | Function |
|---|---|
| 1–2 | video: `11` = 72 Hz modes, `10` = VGA colour, `01` = RGB monitor, `00` = monochrome or VGA mono (no effect with an SM124) |
| 3 | 68K10 core: On = 68000, Off = 68010 (reserved on other cores) |
| 4 | On = 14 MB RAM, Off = 4 MB RAM |
| 5 | On = ALTRAM (for operating systems that support ALTRAM) |
| 6 | On = OS at 0x00E0, Off = OS at 0x00FC |

Proven setting for VGA, 14 MB and ALTRAM with EmuTOS: 1 on, 2 off, 3 on, 4 on, 5 on, 6 on.

**Older cores (before 12/2021)** had a different assignment: switch 1 = 68000/68010, switches 3–2 = video (On-On mono, On-Off 50/60 Hz, Off-On 72 Hz, Off-Off legacy 320×200×4). When reading older guides, you have to reinterpret switches 1–3.

TOS 2.06 does not get along with ALTRAM. The most stable combination is a current EmuTOS with ALTRAM and the 68k10 core.
