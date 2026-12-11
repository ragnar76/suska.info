Suska III-B Zubehör
---
description: Der Downloadadapter für die FPGA-Shell des Suska-III-B und -BF
status: 200
order: 25
siehe: Suska_III-B/anschluesse, Dokumentation/fpga-shell, Suska_III-B/flashen
hinweis: Preis laut [Inventronik-Shop](https://shop.inventronik.de/), Stand Dezember 2026.
---
Neues Zubehör speziell für das III-B gibt es nicht mehr. Der Downloadadapter aus der Suska-IV-Reihe passt aber auch hier.

## Downloadadapter

<!-- Bildquelle: Produktfoto aus dem Inventronik-Webshop (https://shop.inventronik.de/de/startseite/40-suska-iv-downloadadapter.html).
     Vorläufig übernommen, bis eigene Fotos vorliegen. -->
<figure class="page-figure page-figure-side">
<img src="assets/images/suska-iv-downloadadapter.jpg" width="640" height="456" loading="lazy" title="Suska-IV Downloadadapter" alt="Schmale grüne Platine mit einer USB-B-Buchse und einem FTDI-Chip. Daran hängt ein dreiadriges Kabel in Rot, Schwarz und Braun mit einem dreipoligen Stecker an jedem Ende.">
<figcaption>Suska-IV Downloadadapter · Foto: Inventronik</figcaption>
</figure>

Der [Downloadadapter](https://shop.inventronik.de/de/startseite/40-suska-iv-downloadadapter.html) (34,00 €) ist ein USB-Seriell-Adapter mit FTDI-Chip. Er wird zwar als Suska-IV-Zubehör verkauft, funktioniert aber genauso am III-B und III-BF. Linux, Windows und macOS erkennen ihn ohne extra Treiber.

Angeschlossen wird er am **3-poligen UART-Anschluss**, an dem die [FPGA-Shell](?p=Dokumentation/fpga-shell) läuft. Damit kann man TOS und FPGA-Cores flashen und Systeminformationen auslesen, siehe [Flashen](?p=Suska_III-B/flashen).

Im Lieferumfang sind der Adapter, ein USB-Kabel und das Suska-Verbindungskabel. Der Kauf unterstützt als **Supporterprodukt** die Weiterentwicklung von Core und Hardware.

> **Tipp:** Jeder andere USB-Seriell-Adapter (z. B. mit FT232 oder CP2102) tut es auch. Hat er einen Spannungsschalter, stellt man ihn auf **5 V**.

## Quellen

* [shop.inventronik.de](https://shop.inventronik.de/), Produktseite Downloadadapter (Stand Dezember 2026)
