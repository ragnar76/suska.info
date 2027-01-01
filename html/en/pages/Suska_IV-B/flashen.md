Suska IV-B Flashing
---
description: Flashing the AVR firmware, FPGA core and TOS on the Suska-IV-B
status: 200
order: 30
os: linux
siehe: Dokumentation/avr_flashen, Dokumentation/fpga-shell, Dokumentation/quartus_flashen
---
This guide describes how to install the AVR firmware, the FPGA core and the TOS images on the Suska-IV-B.

## Overview

| What | Where it is stored | Tool |
|---|---|---|
| AVR firmware (FPGA shell) | ATmega649 (system controller) | AVR ISP programmer on the **AVR-ISP** connector |
| FPGA core | config flash | FPGA shell (`.rbf`) or USB-Blaster (`.pof`/`.sof`) |
| TOS | TOS flash (8 MB, 16 slots of 512 KB) | FPGA shell (`f-*` commands) |

The board is delivered with a current Falcon core and a current EmuTOS. You only need to flash for updates.

The files are in the GitHub repository [{SUSKA4}](https://github.com/{SUSKA4}):
- `Configware/`: FPGA cores (`.rbf`, `.pof`, `.sof`)
- `Firmware/`: AVR firmware `system-bf.hex`
- `Tos/`: TOS collections
- `HD-Images/`: SD card image

## Preparation

### Opening the case

To work with the FPGA shell, ISP or USB-Blaster, the case has to be opened. The config switches (e.g. for the TOS slot), on the other hand, can be reached from outside through the **sys config** opening.

1. Remove the rear panel.
2. Unscrew the knurled nut on the audio jack.
3. Pull the board out towards the back.

### Connectors on the board

| Label | Purpose |
|---|---|
| **AVR-Debug** (3-pin) | UART to the FPGA shell |
| **AVR-ISP** (6-pin) | flash the AVR firmware |
| **Active Serial** (10-pin) | USB-Blaster, `.pof` into the config flash |
| **JTAG** (10-pin) | USB-Blaster, `.sof` directly into the FPGA |
| AVR-JTAG | **not usable**, JTAG is disabled in the AVR fuses |
| UART_MFP / UART_SCC | the Atari's serial ports (38400 baud each) |
| Configuration (switches 1–10) | config switches, see below |

### Buttons

- **right button:** a long press (about 2 s) switches on or off, a short press triggers a Falcon reset
- **button with the short actuator:** resets the FPGA, normally not needed

### Tools

- USB serial adapter (UART), e.g. the [download adapter](?p=Suska_IV-B/zubehoer#download-adapter)
- µSD card for the AVR µSD slot, FAT16 or FAT32
- terminal program set to **38400 baud, 8N1**, local echo on
- for the AVR firmware: AVR ISP programmer (e.g. AVRISP mkII) and avrdude
- optional: USB-Blaster with Quartus Prime Lite. The FPGA of the IV-B is a Cyclone 10, so you need a current version here and not the 13.0 used for the III boards.

## 1. Connecting to the FPGA shell

1. Connect the UART adapter to **AVR-Debug**.
2. Open the terminal with 38400 baud, 8N1 and local echo.
3. Switch on the board.

After power-on, this appears:

```
...
Input Voltage: 5.24V
ATMEGA-Version: 20250729
FPGA-Coretype: 07 30 (Suska-III/IV-B* FALCON WF68K30)
FPGA-Version: 20YYMMDD
...
*** Suska-III-BF FPGA-Shell ***
BF fpga-shell:>
```

Shell commands:
- `help` shows all commands.
- `info` shows versions and the input voltage.
- `ls` shows the contents of the µSD card.
- `reset` switches the board off.
- The `#` key switches it back on.

## 2. Flashing the AVR firmware

The Suska-IV-B uses the firmware `system-bf.hex` for an ATmega649. That is why the shell identifies itself as "Suska-III-BF".

1. Download `system-bf.hex` from `Firmware/` and check the checksum:
   ```
   md5sum system-bf.hex
   # 467d89d903db93e15de652836f81ee64
   ```
   The checksum is for the version that was in the repository when this guide was written. For a newer firmware, the current sum is in `Firmware/README.md`.
2. **Remove the µSD card from the AVR µSD slot.** ISP and the SD card share the lines.
3. Connect the ISP programmer to **AVR-ISP**.
4. Flash:
   ```
   avrdude -c avrispmkII -p m649 -P usb -F -U f:w:./system-bf.hex
   ```

With `-c` you specify your own programmer type. The `-F` option is needed because avrdude otherwise does not accept the signature of the ATmega649.

### Fuses (only check if necessary)

| Lock | LFuse | HFuse | EFuse |
|---|---|---|---|
| `0x3F` | `0xEF` | `0xD7` | `0xFF` |

You can check them in avrdude's terminal mode:

```
avrdude -c avrispmkII -p m649 -P usb -F -t
avrdude> r lfuse
avrdude> r hfuse
avrdude> r efuse
```

For a brand-new AVR (factory setting 1 MHz), avrdude also needs `-B 10` for a slower ISP clock until the fuses are set.

## 3. Flashing the FPGA core

> **Warning:** If `as-getid` reports the line `Silicon-ID: 17 ** unknown **`, do **not** flash an `.rbf`. Update the AVR firmware first (section 2).

### Option A: via the FPGA shell (`.rbf`)

1. Download the `.rbf` file from `Configware/` and compare the md5 sum with the table in `Configware/README.md`.
2. Copy the file to the µSD card (FAT16/32) and insert the card into the AVR µSD slot (solder side).
3. Switch on the board and connect the terminal to **AVR-Debug**.
4. In the shell:
   ```
   ls                                    # card ok, file present?
   as-getid                              # config flash detected?
   as-write SUSKA_IV_B_FALCON_260409.rbf # write the core to the config flash
   reset                                 # switch the board off
   #                                     # switch the board on
   ```
5. After the restart, `FPGA-Version` shows the new core version.

### Option B: with USB-Blaster and Quartus

| File | Connector | Quartus mode | Effect |
|---|---|---|---|
| `.pof` | **Active Serial** | Active Serial Programming | permanently in the config flash |
| `.sof` | **JTAG** | JTAG | directly into the FPGA, only until the next power-off |

In the Quartus Programmer (menu Tools → Programmer):

1. Select the USB-Blaster as the hardware.
2. Set the matching mode (Active Serial or JTAG).
3. Select the file.
4. Tick **Program/Configure**.
5. Press Start.

With a `.sof` you can test a new core without risk. It survives resets, but is gone after switching off.

### Changes from core 260409 on

- The board now boots from **SCSI** like a real Falcon, no longer from ACSI. So you need a TOS or EmuTOS that boots from SCSI.
- The flash can now hold 16 ROM cartridges.
- The TOS and cartridge flash can be erased in 512 KB segments.

## 4. Flashing TOS

### Replacing a single slot (from core 20260409 with current AVR firmware)

A single 512 KB TOS can be replaced without erasing the entire flash:

```
f-erase <slot>
f-write <slot> tosfile.img
```

`<slot>` is a number from 0 to 15.

### Writing a whole TOS collection

A collection is an 8 MB image with 16 slots of 512 KB.

1. Copy the collection (e.g. `r-b4dbg.img` from `Tos/`) to the µSD card and insert the card into the AVR µSD slot (solder side).
2. Switch on the board and open the shell.
3. Enter these commands:
   ```
   ls                    # file present?
   f-erase all           # erase the entire TOS flash
   ```
4. Wait until the **red LED** stops blinking.
5. Write the collection:
   ```
   f-write 0 r-b4dbg.img # write the collection, then the board boots
   ```

You build your own collection by joining 16 images of 512 KB each. The details, including padding and checking, are under [Creating TOS images](?p=Dokumentation/tos_images):

```
cat leer512k.img leer512k.img tos162de.img tos162uk.img tos206de.img tos206uk.img \
    tos306bf.img tos404bf.img etos140.img tos404bf-68k30l.img leer512k.img \
    leer512k.img leer512k.img etoscurr.img etosdebug.img etoscli.img > r-b4.img
```

`leer512k.img` is an empty 512 KB file ("leer" is German for "empty").

### Layout of `r-b4dbg.img`

For switches 3–6, the upper position = 1 and the lower position = 0.

| Switches 3–6 | TOS |
|---|---|
| 0000 | EmuTOS |
| 1111 | EmuTOS, CLI only (on HDMI and the MFP UART) |
| all others | EmuTOS with debug output on the MFP UART |

### Layout of `r-b4.img` (standard collection)

| Switches 3–6 | TOS | Offset |
|---|---|---|
| 0000, 0001 | empty | 0x000000, 0x080000 |
| 0010 / 0011 | tos162de / tos162uk | 0x100000 / 0x180000 |
| 0100 / 0101 | tos206de / tos206uk | 0x200000 / 0x280000 |
| 0110 | tos306bf | 0x300000 |
| 0111 | tos404bf (needs MMU) | 0x380000 |
| 1000 | etos140 | 0x400000 |
| 1001 | tos404bf-68k30l (without MMU) | 0x480000 |
| 1010–1100 | empty | 0x500000–0x600000 |
| 1101 | etoscurr | 0x680000 |
| 1110 | etosdebug | 0x700000 |
| 1111 | etoscli | 0x780000 |

The two TOS 4.04 variants are patched for booting via ACSI. From core 260409 on, however, the board only boots from SCSI.

## 5. Testing TOS without flashing (Shadow TOS)

A TOS can also be loaded into the RAM behind the ROM, without changing the flash. It stays active until you switch the board off.

- **Loading a ready-made TOS:** Start one of the `SH-*.PRG` programs in the folder `C:\SHADOW`, e.g. `SH-ET121.PRG`.
- **Testing your own image:**
  1. Save the 512 KB image as `C:\TESTTOS.IMG`.
  2. Start `TESTTOS.PRG`.
- **Back to the flashed TOS:** Start `COLDROM.PRG` or switch the board off and on again.

## Config switches (1–10)

| Switch | Function |
|---|---|
| 1–2 | monitor: `10` = VGA, `01` = RGB, `00` = monochrome (SM124). Only on the IV-B with VGA output. On the IV-B with HDMI/DVI output, the switches have no function from core 2K26A on, the core always sets VGA there. |
| 3–6 | TOS slot in binary, switch 3 = MSB, switch 6 = LSB |
| 7 | ON = 68K30 caches off |
| 8 | ON = 68K30 MMU off |
| 9 | ON = 48 MB ALTRAM on |
| 10 | reserved |

## Front LEDs (from core 2K25B)

| LED | Meaning |
|---|---|
| Green | blinks when the SD card is inserted (slow = SDSC, medium = SDHC, fast = SDXC), then steady |
| Red | SD access. If it blinks alternately with green, there is an access error. |
| Blue | error in the IP core (PLL) |
| Yellow | power indicator |

On older cores the colours are swapped: blue ↔ green and yellow ↔ red.

## Sources

- [{SUSKA4}](https://github.com/{SUSKA4}): `Firmware/README.md`, `Configware/README.md`, `Configware/howto-rbf.txt`, `Tos/README.md`, `Documents/`
- Emails (2025)
