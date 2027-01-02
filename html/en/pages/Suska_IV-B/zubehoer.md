Suska IV-B Accessories
---
description: Extension board, PS/2 option, download adapter and Wi-Fi module for the Suska-IV-B
status: 200
order: 25
siehe: Suska_IV-B/anschluesse, Dokumentation/fpga-shell, Suska_IV-B/tipps
hinweis: Prices according to the [Inventronik shop](https://shop.inventronik.de/), as of December 2026. The parts are made by hand, the delivery time is about three weeks.
---
Inventronik offers four accessories for the Suska-IV-B. Three of them (PS/2 option, download adapter and Wi-Fi) are **supporter products**: buying them supports the further development of cores and hardware.

| Accessory | Purpose | Connector on the board | Price |
|---|---|---|---|
| [Extension board](#extension-board) | MIDI, printer, Falcon game ports, second joystick | Extension | €166.00 |
| [PS/2 option](#ps-2-option) | PS/2 keyboard and mouse | PS/2 Option | €34.00 |
| [Download adapter](#download-adapter) | connection to the FPGA shell from a PC | AVR-Debug | €34.00 |
| [Wi-Fi](#wi-fi) | Wi-Fi via a Raspberry Pi Pico W | Pico WIFI (Micro-USB) | €34.00 |

## Extension board

<!-- Bildquelle: Produktfoto aus dem Inventronik-Webshop (https://shop.inventronik.de/de/startseite/38-suska-iv-b-extensionboard.html).
     Vorläufig übernommen, bis eigene Fotos vorliegen. -->
<figure class="page-figure page-figure-side">
<img src="assets/images/suska-iv-b-extensionboard.jpg" width="640" height="462" loading="lazy" title="Suska-IV-B extension board" alt="Green circuit board, photographed at an angle from above. At the back left a wide 25-pin printer socket, next to it a 9-pin joystick socket and two round MIDI sockets. At the front two 15-pin Falcon game port sockets and a small jack labelled “Host Interface”. On the left a box header labelled “I/O Expander”.">
<figcaption>Suska-IV-B extension board · Photo: Inventronik</figcaption>
</figure>

The [extension board](https://shop.inventronik.de/de/startseite/38-suska-iv-b-extensionboard.html) adds interfaces that the small case does not have:

* **MIDI**
* **Printer port** (IEEE 1284, parallel)
* the two **Falcon game ports** (enhanced joystick)
* a **second joystick**
* a connector for small extensions of your own

The board is attached to the internal **Extension** connector with a data cable, which also supplies its power. The signals are transferred **serially** between the board and the Suska. The data rates are therefore lower than with real parallel interfaces, but sufficient for usual applications.

> **Note:** According to the shop, the board is aimed at experienced users and developers. The matching FPGA configuration is still experimental at present.

Included are the board, the connection cable and a short guide.

## PS/2 option

<!-- Bildquelle: Produktfoto aus dem Inventronik-Webshop (https://shop.inventronik.de/de/startseite/39-suska-iv-ps2-option.html).
     Vorläufig übernommen, bis eigene Fotos vorliegen. -->
<figure class="page-figure page-figure-side">
<img src="assets/images/suska-iv-ps2-option.jpg" width="570" height="640" loading="lazy" title="Suska-IV PS/2 option" alt="Small green circuit board on four standoffs. On it a metal housing with two round PS/2 sockets one above the other, green for the mouse at the top, purple for the keyboard at the bottom. The board is labelled “Suska-IV-B PS/2 Option, Inventronik GmbH 2025”.">
<figcaption>Suska-IV PS/2 option · Photo: Inventronik</figcaption>
</figure>

The [PS/2 option](https://shop.inventronik.de/de/startseite/39-suska-iv-ps2-option.html) is a small module with a cable for the internal box header **PS/2 Option**. It lets you connect a PS/2 keyboard and a PS/2 mouse. The devices are detected automatically after a cold start.

This is especially useful when the USB drivers are not (yet) running, see [Emergency: PS/2](?p=Suska_IV-B/tipps#emergency-ps-2). A PS/2 mouse or keyboard also works alongside USB.

> **Warning:** According to the shop, the Suska case has no space for the module.

## Download adapter

<!-- Bildquelle: Produktfoto aus dem Inventronik-Webshop (https://shop.inventronik.de/de/startseite/40-suska-iv-downloadadapter.html).
     Vorläufig übernommen, bis eigene Fotos vorliegen. -->
<figure class="page-figure page-figure-side">
<img src="assets/images/suska-iv-downloadadapter.jpg" width="640" height="456" loading="lazy" title="Suska-IV download adapter" alt="Narrow green circuit board with a USB-B socket and an FTDI chip. Attached to it is a three-wire cable in red, black and brown with a three-pin connector at each end.">
<figcaption>Suska-IV download adapter · Photo: Inventronik</figcaption>
</figure>

The [download adapter](https://shop.inventronik.de/de/startseite/40-suska-iv-downloadadapter.html) is a USB serial adapter with an FTDI chip and a matching cable for the **AVR-Debug** connector. Linux, Windows and macOS recognise it without extra drivers.

You use it to talk to the [FPGA shell](?p=Dokumentation/fpga-shell) on the system microcontroller, for example to write TOS to the flash, change the FPGA core or read out system information. How this works is described under [Flashing](?p=Suska_IV-B/flashen).

Included are the adapter, a USB cable and the Suska connection cable. If you already have a USB serial adapter, you can use that and only need a matching cable. The download adapter also fits the [III-B](?p=Suska_III-B/zubehoer) and [III-C](?p=Suska_III-C/zubehoer).

## Wi-Fi

<!-- Bildquelle: Produktfoto aus dem Inventronik-Webshop (https://shop.inventronik.de/de/startseite/43-suska-iv-wlan.html).
     Vorläufig übernommen, bis eigene Fotos vorliegen. -->
<figure class="page-figure page-figure-side">
<img src="assets/images/suska-iv-wlan.jpg" width="640" height="514" loading="lazy" title="Raspberry Pi Pico W as a Wi-Fi module" alt="A Raspberry Pi Pico W: an elongated green circuit board with golden solder pads along both long sides, without pin headers. At the top a metal shield over the radio module, in the middle the RP2040 chip with the Raspberry logo, at the bottom right the Micro-USB socket and the “BOOTSEL” button.">
<figcaption>Raspberry Pi Pico W as a Wi-Fi module · Photo: Inventronik</figcaption>
</figure>

The [Wi-Fi module](https://shop.inventronik.de/de/startseite/43-suska-iv-wlan.html) is a **Raspberry Pi Pico W** that plugs directly onto the internal Micro-USB connector **Pico WIFI**. It connects the Suska to your Wi-Fi. The front and rear panels of the case are made of plastic so that the radio signal can get through.

The Pico W runs [picoWifi by C. Zietz](https://github.com/czietz/picowifi). Setting it up is easy, and if you do not feel up to it, Inventronik will do it for you free of charge, according to the shop. How to set up the module, transfer files and go online is described under [Wi-Fi and Internet](?p=Suska_IV-B/wlan).

Included are the Pico W, fixing dowels and a short guide.

> **Tip:** If you build the module yourself, use a Pico W **without** soldered pin headers, otherwise it will not fit flat on the connector.

## Sources

* [shop.inventronik.de](https://shop.inventronik.de/), product pages (as of December 2026)
* [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/000_a_leaflet.md`, `015_howto-wifi.md`, `016_keyboards_and_mice.md`
