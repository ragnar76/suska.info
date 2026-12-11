Suska III-B Hardware
---
description: Aufbau und Bausteine des Suska-III-B und III-BF
status: 200
order: 10
hinweis: Zum III-B gibt es kein ausführliches Handbuch. Diese Seite fasst zusammen, was aus Readmes, Core-Dateien und Mails bekannt ist. Ergänzungen sind willkommen!
---
<!-- Bildquelle: Foto aus dem Inventronik-Webshop (https://shop.inventronik.de/).
     Vorläufig übernommen, bis eigene Fotos vorliegen. -->
<figure class="page-figure page-figure-side">
<img src="assets/images/suska3b_proto.jpg" width="400" height="450" loading="lazy" title="Prototyp des Suska-III-B" alt="Grüne Platine von oben. In der Mitte ein großer quadratischer Chip mit der Aufschrift Altera Cyclone III. Oben zwei 9-polige Sub-D-Buchsen, zwei Wannenstecker und eine USB-Buchse. Links eine Knopfzelle und unten links ein SD-Kartenslot mit eingesteckter 2-GB-Karte. Unten ein roter DIP-Schalterblock, eine Klinkenbuchse und durchsichtige Leuchtdioden.">
<figcaption>Prototyp des Suska-III-B · Foto: Inventronik</figcaption>
</figure>

Das Suska-III-B ist eine kompakte, günstigere Variante der Suska-III-Reihe, seit Herbst 2020 erhältlich. Es bildet einen **Atari STE** nach. Anders als beim III-C übernimmt hier ein einziger Mikrocontroller alle Hilfsaufgaben, und die Festplatte hängt über die **Gigafile** (ACSI-zu-SD) an der SD-Karte.

## Eckdaten

| | III-B | III-BF |
|---|---|---|
| FPGA | Altera Cyclone III, **EP3C25** | Intel Cyclone 10 LP, **10CL120** |
| System-Controller | ATmega644, 8 MHz | ATmega649a, 16 MHz |
| ALTRAM | 16 MB | 32 Bit breit, im selben Chip wie das ST-RAM |
| TOS-Flash | 8 MB, 16 Slots à 512 KB | 8 MB, 16 Slots à 512 KB |
| SD-Karte | am AVR, unterer Slot (Gigafile + FPGA-Shell) | 2 µSD-Slots |
| FPGA-Shell | nur beim Einschalten erreichbar | dauerhaft, eigene UARTs |
| Stromversorgung | | USB-C |

Weitere Bausteine laut Core: SDRAM, Video-DAC, Audio-DAC über SPI und die Echtzeituhr DS1392 (wie beim III-C).

## Der System-Controller

Beim B- und BF-Board ist die [FPGA-Shell](?p=Dokumentation/fpga-shell) **Pflicht**. Der AVR

* schaltet das Board ein und aus,
* lädt das FPGA,
* bedient PS/2-Tastatur, -Maus und den Joystick,
* stellt die SD-Karte als Festplatte bereit und
* flasht Core und TOS von der SD-Karte.

Die Firmware ist ab Werk installiert. Beim III-B teilt sich die Shell die serielle Leitung mit der Tastatur, deshalb muss man sie beim Einschalten mit einem Tastendruck „festhalten“.

## Cores

Auf der Daten-CD (Januar 2022) liegen Cores der Version **2K21A** für drei CPUs, jeweils mit und ohne Floppy-Emulation:

| Core | Bemerkung |
|---|---|
| STE 68K00 | ab Werk installiert |
| STE 68K10 | wählt den CPU-Modus über die TOS-Adresse (0xFC.. = 68000, 0xE0.. = 68010) |
| STE 68K30L | 68030 ohne MMU, das Maximum für das B-Board |

Für einen Falcon-Core ist das FPGA des B-Boards zu klein. Das BF hat mit dem Cyclone 10 LP deutlich mehr Platz. Empfehlenswert sind Cores **ohne** Floppy-Emulation, siehe [Tipps](?p=Suska_III-B/tipps).

## Unterlagen

* Daten-CD Suska-III-B (Januar 2022): Readme, Userguide, Cores, TOS-Kollektion und SD-Karten-Image
* *Suska-III-B setup procedure* (Inventronik, 2016)
* Firmware: [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware)
* Cores und Releasenotes: [experiment-s.de](http://www.experiment-s.de/en/download/)
