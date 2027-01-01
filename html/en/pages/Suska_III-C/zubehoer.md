Suska III-C Accessories
---
description: The download adapter for the FPGA shell and the system controller of the Suska-III-C
status: 200
order: 25
siehe: Suska_III-C/anschluesse, Dokumentation/fpga-shell, Suska_III-C/flashen
hinweis: Price according to the [Inventronik shop](https://shop.inventronik.de/), as of December 2026.
---
There are no new accessories made specifically for the III-C any more. But the download adapter of the Suska-IV series fits here too.

## Download adapter

<!-- Bildquelle: Produktfoto aus dem Inventronik-Webshop (https://shop.inventronik.de/de/startseite/40-suska-iv-downloadadapter.html).
     Vorläufig übernommen, bis eigene Fotos vorliegen. -->
<figure class="page-figure page-figure-side">
<img src="assets/images/suska-iv-downloadadapter.jpg" width="640" height="456" loading="lazy" title="Suska-IV download adapter" alt="Narrow green circuit board with a USB-B socket and an FTDI chip. Attached to it is a three-wire cable in red, black and brown with a three-pin connector at each end.">
<figcaption>Suska-IV download adapter · Photo: Inventronik</figcaption>
</figure>

The [download adapter](https://shop.inventronik.de/de/startseite/40-suska-iv-downloadadapter.html) (€34.00) is a USB serial adapter with an FTDI chip. It is sold as a Suska-IV accessory but works just as well on the III-C. Linux, Windows and macOS recognise it without extra drivers.

On the III-C there are two connectors it fits:

| Connector | Purpose |
|---|---|
| SDC_DEBUG (X43) | [FPGA shell](?p=Dokumentation/fpga-shell) on the SDC AVR: flashing TOS and FPGA cores |
| SYSCTRL_DEBUG (X47) | UART of the system controller, e.g. for troubleshooting |

How to flash with it is described under [Flashing](?p=Suska_III-C/flashen).

Included are the adapter, a USB cable and the Suska connection cable. As a **supporter product**, buying it supports the further development of cores and hardware.

> **Tip:** Any other USB serial adapter (e.g. with FT232 or CP2102) will do as well. If it has a voltage switch, set it to **5 V**.

## Sources

* [shop.inventronik.de](https://shop.inventronik.de/), download adapter product page (as of December 2026)
