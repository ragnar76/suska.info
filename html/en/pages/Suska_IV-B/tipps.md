Suska IV-B Tips
---
description: Tips, tricks and known problems of the Suska-IV-B
status: 200
order: 40
---
These tips come from emails (2025) and the repository [{SUSKA4}](https://github.com/{SUSKA4}).

## Getting started

* The IV-B is a **Falcon** with 14 MB RAM and 48 MB ALTRAM, USB (mouse, keyboard, sticks), Wi-Fi via picoWifi and digital video.
* A current Falcon core and EmuTOS are installed at the factory. The supplied SD card boots with EmuTOS and with TOS (HDDRIVER demo) and already has the USB drivers set up.
* A public STE core only exists in rudimentary form. TOS 1.x and 2.x therefore do not currently make sense.
* **Insert a button cell** (Renata/Varta 364), otherwise the date and time will be wrong.
* Power supply: USB-C with 5 V, at least 1.5 A recommended.

## USB

* The USB chip has 4 ports, three are brought out (two at the rear, one inside for the picoWifi). The original Lightning drivers only know two ports. The adapted drivers are at [umatthe/freemint (branch USB1164)](https://github.com/umatthe/freemint/tree/USB1164) and are already installed on the supplied SD card.
* The Lightning stack cannot handle several mice or keyboards at the same time. A PS/2 mouse or keyboard alongside USB works.

### When a USB device acts up

1. First boot without external devices. The root hub and picoWifi should appear.
2. Then plug the devices in one at a time, each of them once in the right and once in the left port.
3. Reboot after a "bad" device.
4. The small green LEDs next to the USB sockets should be lit steadily. If one flickers, the port is probably not supplying enough power.
5. `info` in the [FPGA shell](?p=Dokumentation/fpga-shell) shows the input voltage.

* The debug profiles `blitz-debug` and `usbdriver-debug` in the HD image (XBoot) make USB very unreliable. Do not use them in normal operation.
* Since the core of 11 October 2025, mouse/keyboard combo devices are recognised better.
* Testing a USB stick: `C:\SUSKA\TESTS\TST_FSYS.TOS` writes `FSYS_206.TXT` to C:. A few errors in negative special cases are normal.

### Emergency: PS/2

The board has a box header called **PS/2 Option**. With the PS/2 option (accessory) or a home-made adapter, you can operate the board even without working USB drivers.

## Wi-Fi with picoWifi

The detailed guide, from installing the firmware to going online with STinG or FreeMiNT, is under [Wi-Fi and Internet](?p=Suska_IV-B/wlan). Just the essentials here:

* Use the normal [picoWifi by C. Zietz](https://github.com/czietz/picowifi), not the picoWifi 2 (untested). It lies flat on the internal Micro-USB connector, so do **not** solder **pin headers** into the IOs.
* It is best to store the Wi-Fi credentials on the picoWifi, then you do not need a `UIP.CFG`. If there are problems, delete a faulty `UIP.CFG`.
* `C:\UIPWIFI.TOS` reports the IP address. `F2` shows the link and Wi-Fi status. The green LED on the picoWifi lights up as soon as it is connected to the Wi-Fi.

### Transferring files over Wi-Fi

With `UIPWIFI.TOS` running:

* open `http://<IP-of-the-Suska>` in a browser, or
* on Linux use `pftp <IP-of-the-Suska>`, leave user and password empty, then `cd c`, `bin`, `put FILE`.

## Trying out TOS

* `TESTTOS.PRG`: save a 512 KB TOS as `C:\TESTTOS.IMG` and start the program. The TOS stays active until you switch off, the flash stays unchanged.
* More about this under [Shadow TOS](?p=Dokumentation/allgemeine_tipps).

## EmuTOS and TOS 4

* If the screen builds up slowly with the EmuTOS from the EmuTOS website, use the adapted `etoscurr.img`. It uses the Blitter even with ALTRAM. Where to find it and how to build it yourself is described under [EmuTOS for the IV-B](?p=Dokumentation/tos_images#emutos-for-the-iv-b).
* In the collection `r-b4dbg.img`: switch setting 0000 = normal EmuTOS, 1111 = EmuTOS with command line, all others = debug EmuTOS.
* For TOS 4.04 there is a patch ([TOSPATCH](https://www.markusheiden.de/atari/tospatch.html) by Markus Heiden, `TOSPATCH.TTP` with `404_BF.FIL`) on the SD card, see also [Creating TOS images](?p=Dokumentation/tos_images). Since core 20260409, the core boots from **SCSI** instead of ACSI. Older guides that talk about booting from ACSI are therefore outdated.

## FreeMiNT

* **Turn off the MMU** (config switch 8 to On), otherwise you get illegal instruction errors. `mint000` has proven itself.
* If you start the `.prg` drivers, you are using Lightning's TOS drivers, not the MiNT drivers. Guide: [Lightning ST in the newtosworld wiki](https://wiki.newtosworld.de/index.php?title=Lightning_ST).

## Known problems

According to the [2K26A release notes](http://download.experiment-s.de/Configware/2K26A/Releasenotes-2K26A.txt):

* The STE cores may not work properly with HDMI, because HDMI requires a minimum resolution.
* The AVR firmware can only be flashed without a card in the AVR µSD slot, see [Flashing](?p=Suska_IV-B/flashen).
* With EmuTOS and the Blitter enabled, the menus froze when PS/2 devices were used. This has been fixed since core 2K26A, and USB devices were never affected.
* Fixed in newer cores: an addressing error in the 68K30 (since then **HDDRIVER V13** works) and errors in the SCSI controller 5380, so the Gigafile works via SCSI.

Problems with TOS and programs that affect all Suskas are listed under [General tips](?p=Dokumentation/allgemeine_tipps#known-problems).

## Serial ports

* UART_MFP and UART_SCC run at 38400 baud. Depending on the (Emu)TOS, debug output appears on the MFP UART. With the command-line EmuTOS, EmuCON runs there. For that, it is better to turn off local echo in the terminal.

See also the [general tips for all Suskas](?p=Dokumentation/allgemeine_tipps).
