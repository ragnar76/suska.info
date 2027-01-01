Suska IV-B Overview
---
description: The Suska IV-B at a glance
status: 200
order: 1
---
<img class="img-fluid mx-auto d-block mb-3" src="assets/images/suska4b.jpg" alt="The Suska IV-B">

The **Suska-IV-B** is an FPGA-based computer compatible with the Atari Falcon. It was presented in August 2025 by Wolfgang Förster (Inventronik), while the firmware and many tools come from the community. A small case holds a large Cyclone 10 FPGA, a 68030, 14 MB ST RAM and 48 MB ALTRAM, USB and optional Wi-Fi.

## At a glance

* **Falcon core** with 68030, Blitter and Videl, delivered with EmuTOS
* **64 MB SDRAM:** 14 MB ST RAM and 48 MB ALTRAM
* **USB** for keyboard, mouse and sticks (Lightning-compatible), **Wi-Fi** via an internal picoWifi
* **SD card** as the hard disk, a ready-made image with drivers is included
* **16 TOS slots** in flash, selected by DIP switch
* Powered via **USB-C** (5 V)

## Getting started

1. Plug the USB keyboard and mouse in at the back and connect the monitor to DVI.
2. Connect a USB power supply of at least 1.5 A.
3. Press the right button for about 2 seconds: the Suska switches on and boots EmuTOS from the SD card.
4. Check the button cell (Renata/Varta 364), otherwise the time will be wrong.

If you want Wi-Fi, plug a picoWifi onto the internal Micro-USB connector and start `C:\UIPWIFI.TOS`. The guide is under [Wi-Fi and Internet](?p=Suska_IV-B/wlan).

## All pages about the IV-B

| Page | Contents |
|---|---|
| [Hardware](?p=Suska_IV-B/hardware) | FPGA, memory, USB, core versions, accessories |
| [Connectors](?p=Suska_IV-B/anschluesse) | connectors outside and inside, buttons, LEDs, config switches |
| [Accessories](?p=Suska_IV-B/zubehoer) | extension board, PS/2 option, download adapter, Wi-Fi |
| [Flashing](?p=Suska_IV-B/flashen) | installing the AVR firmware, FPGA core and TOS |
| [Wi-Fi and Internet](?p=Suska_IV-B/wlan) | setting up the picoWifi, transferring files, going online with STinG or FreeMiNT |
| [Tips](?p=Suska_IV-B/tipps) | USB, Wi-Fi, EmuTOS, FreeMiNT and known problems |

There is also a [blog post about the new Suska](?p=blog/003_neue_suska).

## Outlook

According to the [2K26A release notes](http://download.experiment-s.de/Configware/2K26A/Releasenotes-2K26A.txt), the "Suska-IV-B sequencer" will probably come next. A **Suska-IV-C** has also been announced. An IDE interface has already been prepared for it in the Falcon core.

## Links

* Documentation, firmware, cores and HD images: [{SUSKA4} on GitHub](https://github.com/{SUSKA4})
* Downloads: [experiment-s.de](http://www.experiment-s.de/en/download/)
* Accessories (extension board, PS/2 option, download adapter, Wi-Fi): [shop.inventronik.de](https://shop.inventronik.de/), overview under [Accessories](?p=Suska_IV-B/zubehoer)
