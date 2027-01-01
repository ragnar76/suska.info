Flashing the AVR
---
description: How to flash the AVR microcontrollers of the Suska boards with avrdude
status: 200
order: 20
os: linux
---
Every Suska has at least one Atmel AVR microcontroller. It runs the firmware, i.e. the **FPGA shell**. This page explains flashing in general. The matching files, fuses and connectors are on the pages for the individual boards:

* [Flashing the Suska III-C](?p=Suska_III-C/flashen)
* [Flashing the Suska III-B](?p=Suska_III-B/flashen)
* [Flashing the Suska IV-B](?p=Suska_IV-B/flashen)

## 1. What you need

* an **AVR ISP programmer**, e.g. AVRISP mkII or a compatible clone (USBasp works too, then use `-c usbasp`)
* **avrdude**, on Linux usually from the package manager (`sudo apt install avrdude`), on Windows as `avrdude.exe`
* the firmware as a `.hex` file from the repository [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware) (directory `bin/`)

## 2. Which AVR, which fuses?

| Board | Controller | Chip | Lock | LFuse | HFuse | EFuse | Firmware |
|---|---|---|---|---|---|---|---|
| III-C | SD card controller | ATmega644, 16 MHz | `0x3F` | `0xE0` | `0xD4` | `0xFF` | `sdc-c.hex` |
| III-C | system controller | ATmega16, 8 MHz | `0x3F` | `0xFF` | `0xDF` | – | legacy |
| III-C | PS/2 controller | ATmega16, 4 MHz | `0x3F` | `0xDF` | `0x45` | – | legacy |
| III-B | system controller | ATmega644, 8 MHz | `0x3F` | `0xE7` | `0xD9` | `0xFF` | `system-b.hex` |
| IV-B | system controller | ATmega649, 16 MHz | `0x3F` | `0xEF` | `0xD7` | `0xFF` | `system-bf.hex` |

On the III-C you normally only flash the SD card controller. The system and PS/2 controllers run the legacy firmware and do not need to be touched.

## 3. Before you start

<div class="alert alert-warning" role="alert">
<strong>Do not insert an SD card!</strong> The ISP connector and the SD card use the same lines of the AVR. Programming does not work with a card inserted.
</div>

* Switch off the board and plug in the ISP cable. **Watch out for pin 1:** it is marked red on the ribbon cable. The pinout of the 6-pin and 10-pin ISP connectors is in the article [AVR In System Programmer](https://www.mikrocontroller.net/articles/AVR_In_System_Programmer) on mikrocontroller.net (in German).
* Switch on the board.
* With `-c` you specify your own programmer. `avrispmkII` fits most clones.

## 4. Checking the fuses

avrdude has a terminal mode (`-t`) in which you can read the fuses:

```
avrdude -c avrispmkII -p m644 -P usb -t
avrdude> r lfuse
avrdude> r hfuse
avrdude> r efuse
avrdude> quit
```

For the IV-B, use `-p m649 -F`. The `-F` is needed because avrdude otherwise rejects the signature of the ATmega649.

If the values match the table above, you can jump straight to step 6.

## 5. Setting the fuses (only if different)

Example for the SDC AVR of the III-C:

```
avrdude -c avrispmkII -p m644 -P usb -t
avrdude> w lf 0 0xe0
avrdude> w hf 0 0xd4
avrdude> w ef 0 0xff
avrdude> quit
```

**Brand-new AVR:** From the factory, an AVR runs at 1 MHz. To set the fuses, avrdude then also needs `-B 10` so that the SPI clock drops to about 100 kHz. Once the fuses are set, the AVR runs at 8 or 16 MHz and you leave out `-B 10` again.

<div class="alert alert-danger" role="alert">
Wrong fuses can make the AVR unusable, e.g. if SPIEN is cleared or a clock source is selected that does not exist. Only use the values from the table!
</div>

## 6. Flashing the firmware

```
avrdude -c avrispmkII -p m644 -P usb -U f:w:sdc-c.hex
```

or for the IV-B:

```
avrdude -c avrispmkII -p m649 -P usb -F -U f:w:system-bf.hex
```

avrdude erases the chip, writes the firmware and reads it back to check it. At the end it should say `flash verified` and `Fuses OK`.

## 7. Afterwards

Unplug the ISP cable, insert the SD card again and restart the board. You can tell from the [FPGA shell](?p=Dokumentation/fpga-shell) whether the firmware is running.
