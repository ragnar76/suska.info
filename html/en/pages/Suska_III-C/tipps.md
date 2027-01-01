Suska III-C Tips
---
description: Tips, tricks and known problems of the Suska-III-C
status: 200
order: 40
---
Most of these tips come from emails (2021–2024). They refer to the cores from the end of 2021 onwards.

## Which TOS with which core?

* **For everyday use:** a current EmuTOS with ALTRAM and the **68K10 core**. FreeMiNT also runs stably with it. The 68K30L core is not faster.
* **ALTRAM and Blitter:** Since the cores of December 2021, the Blitter works in the 32-bit address space. With a suitable EmuTOS, 48 MB ALTRAM and the Blitter work at the same time. Older EmuTOS versions turn off the Blitter as soon as they find ALTRAM.
* **TOS 2.06 cannot cope with ALTRAM.** Turn off config switch 5. If you get bombs under TOS 2.06, this is the first thing to check.
* **TOS 2.06 with HDDRIVER does not boot in 68010 mode:** switch to 68000 mode or delete `NEWDESK.INF`. The problem does not occur with the 68K30L core.
* **68000 and 68010 mode** are equally fast on the 68K10 core. The switch only changes the stack frame for exceptions.
* **TOS 3.06** only runs with the 68K30L core, and only as the patched `tos306bf`. More of a proof of concept.
* **68K30L core:** 68030 code runs as long as it contains no MMU instructions. Programs that need an MMU (e.g. Outside) do not run.
* **FreeMiNT:** install the 68000 version.
* **TOS does not boot?** Check config switch 6: TOS 1.00–1.04 need Off (0x00FC), TOS 1.62/2.0x and EmuTOS need On (0x00E0).

## Config switch SW4

Since December 2021, the assignment has been the same for all STE and Falcon cores. Switch 1 is the leftmost, On = 1.

| Switch | Function |
|---|---|
| 1–2 | video: `11` = 72 Hz modes, `10` = VGA colour, `01` = RGB monitor, `00` = monochrome or VGA mono (no effect with an SM124) |
| 3 | 68K10 core: 68000 or 68010, otherwise reserved |
| 4 | On = 14 MB RAM, Off = 4 MB RAM |
| 5 | On = ALTRAM |
| 6 | On = OS at 0x00E0, Off = OS at 0x00FC |

Proven setting for VGA, 14 MB and ALTRAM: 1 on, 2 off, 3 on, 4 on, 5 on, 6 on.

<div class="alert alert-warning" role="alert">
The sources contradict each other about switch 3: the core listing says "On = 68K00, Off = 68K10", while an email says that Off activates 68000 mode. If in doubt, try it on your own board.
</div>

Older cores (before 12/2021) had a different assignment: switch 1 = 68000/68010, switches 3–2 = video. Older guides and the user manual describe this old assignment.

## SD card on the SDC AVR

* **FAT16 or FAT32, max. 32 GB.** Long file names work. Some cards still do not work, in that case try another one.
* The slot is on the **underside of the board**: insert the card with the label facing down.
* If `ls` stays empty or `mmc_init Error` appears: remove the card while the board is running, insert it again and repeat `ls`. `trace 3` shows debug output.
* The SD card does not work as long as the ISP programmer is connected.
* **Hardware fix for stubborn problems:** remove R285 and bridge R276 (or, according to Wolfgang, fit about 330 Ω). The card's data signal DO must not be divided down, only CS, DI and SCLK. Also check the solder joint at the 33 Ω resistor.
* If solder jumper **SJ9** is open, there is usually no firmware on the SDC AVR.

## Hard disk: IDE and CF

* The CF slot and the IDE port are on the same interface. With cable select, IDE is the master and CF the slave.
* If you have CF problems, first connect **nothing at all** to the IDE port, not even an empty cable, and plug the CF card directly into the slot.
* An HD image for CF is written with byte swapping: `dd if=hd.img of=/dev/sdX conv=swab`. More on this under [General tips](?p=Dokumentation/allgemeine_tipps).
* Gigafile (ACSI) on the III-C: more or less stable depending on the core. But thanks to IDE/CF you do not need it.

## Serial port and remote control

* With the current cores, the serial port at the front (RJ45, RS232 levels) runs at a **fixed 38400 baud**, no matter what the software sets. If you only get garbage, set the terminal to 38400.
* With `etoscli` (an EmuTOS that starts straight into the console), the board can be operated entirely without a monitor and keyboard.

## Joystick

* Port A is the rear port next to MIDI, the front one is enhanced joystick port 1.
* Adapter from the 15-pin port to a normal 9-pin joystick: 9 → GND (DB9 pin 8), 10 → Fire (6), 11 → Right (4), 12 → Left (3), 13 → Down (2), 14 → Up (1).
* Reading a JagPad: set pins 2, 3, 4 as outputs to GND, then pins 10–14 can be read.

### SD card on the joystick port

Handy for exchanging data:

* Breakout board with level shifter, e.g. "DEBO MICROSD 2" from Reichelt. Plain voltage dividers do not work. To be on the safe side, add 330 Ω in MISO.
* Needs a core with the joyport patch (included in Wolfgang's cores).
* Works best with an EmuTOS with built-in MMC/joystick SPI driver (by C. Zietz). The card is then a removable drive, and you can even boot from it.
* The old driver `SDEXTJOY.PRG` has a bug with SDHC cards and cluster sizes > 1 and often has to be started twice.

## USB and network

* The USB socket at the front cannot be used by Atari software, there is no driver for the chip behind it.
* Lightning USB is possible with a special core and a small hub board on the LCD port. The adapted drivers are at [umatthe/freemint (branch USB1164)](https://github.com/umatthe/freemint/tree/USB1164). With it, mouse, keyboard, picoWifi and USB sticks work. Only one-off units exist, but it can be rebuilt.

## Falcon core (experimental)

`Falcon-c.rbf` is essentially an STE with Combel and Videl, without DSP. EmuTOS recognises it as a Falcon, and there is a patched version of TOS 4.04. The picture flickers a little because the video RAM is connected with only 16 bits. Without ACSI there is no Gigafile, but the joystick SD adapter works.

According to the [2K26A release notes](http://download.experiment-s.de/Configware/2K26A/Releasenotes-2K26A.txt), the picture quality of the Falcon core is not perfect because of the board layout, and USB sometimes does not work properly with it. With the **68K00 core**, USB does not work at all: the core does read the revision register of the USB chip, but there is no further access after that.

## Miscellaneous

* **Core does not start properly:** The cores are sensitive to leftover state in the FPGA and RAM. Disconnect the power completely and **wait one minute**. On the Suska-C, it takes a long time for the RAM to lose its contents.
* **Case button:** Solder any push button in parallel to SW7. Use two pins that do not measure 0 Ω to each other, because pairs of pins are connected internally in the button.
* **LCD port:** The LCDs need additional voltages, some of them negative, which are not generated on the board. The port is therefore more suitable as a user port for experiments.
* **Floppy:** SW3-7 (MST_Config) tells newer TOS versions that there is an HD drive. The core does not care, it queries the drive itself.
* The sound of the Spacer arcade core only comes out of the internal speaker connector (X17), not the line-out.

See also the [general tips for all Suskas](?p=Dokumentation/allgemeine_tipps).
