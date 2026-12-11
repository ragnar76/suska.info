Suska III-C Zubehör
---
description: Der Downloadadapter für die FPGA-Shell und den System-Controller des Suska-III-C
status: 200
order: 25
siehe: Suska_III-C/anschluesse, Dokumentation/fpga-shell, Suska_III-C/flashen
hinweis: Preis laut [Inventronik-Shop](https://shop.inventronik.de/), Stand Dezember 2026.
---
Neues Zubehör speziell für das III-C gibt es nicht mehr. Der Downloadadapter aus der Suska-IV-Reihe passt aber auch hier.

## Downloadadapter

<!-- Bildquelle: Produktfoto aus dem Inventronik-Webshop (https://shop.inventronik.de/de/startseite/40-suska-iv-downloadadapter.html).
     Vorläufig übernommen, bis eigene Fotos vorliegen. -->
<figure class="page-figure page-figure-side">
<img src="assets/images/suska-iv-downloadadapter.jpg" width="640" height="456" loading="lazy" title="Suska-IV Downloadadapter" alt="Schmale grüne Platine mit einer USB-B-Buchse und einem FTDI-Chip. Daran hängt ein dreiadriges Kabel in Rot, Schwarz und Braun mit einem dreipoligen Stecker an jedem Ende.">
<figcaption>Suska-IV Downloadadapter · Foto: Inventronik</figcaption>
</figure>

Der [Downloadadapter](https://shop.inventronik.de/de/startseite/40-suska-iv-downloadadapter.html) (34,00 €) ist ein USB-Seriell-Adapter mit FTDI-Chip. Er wird zwar als Suska-IV-Zubehör verkauft, funktioniert aber genauso am III-C. Linux, Windows und macOS erkennen ihn ohne extra Treiber.

Beim III-C gibt es zwei Stecker, an die er passt:

| Anschluss | Wofür |
|---|---|
| SDC_DEBUG (X43) | [FPGA-Shell](?p=Dokumentation/fpga-shell) auf dem SDC-AVR: TOS und FPGA-Cores flashen |
| SYSCTRL_DEBUG (X47) | UART des System-Controllers, z. B. für die Fehlersuche |

Wie man damit flasht, steht unter [Flashen](?p=Suska_III-C/flashen).

Im Lieferumfang sind der Adapter, ein USB-Kabel und das Suska-Verbindungskabel. Der Kauf unterstützt als **Supporterprodukt** die Weiterentwicklung von Core und Hardware.

> **Tipp:** Jeder andere USB-Seriell-Adapter (z. B. mit FT232 oder CP2102) tut es auch. Hat er einen Spannungsschalter, stellt man ihn auf **5 V**.

## Quellen

* [shop.inventronik.de](https://shop.inventronik.de/), Produktseite Downloadadapter (Stand Dezember 2026)
