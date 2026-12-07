Suska III-C Hardware
---
description: Aufbau und Bausteine des Suska-III-C
status: 200
order: 10
---
Das Suska-III-C ist ein FPGA-Board von Inventronik (Wolfgang Förster und Jens Carroll), das als Atari-ST/STE-Nachbau entworfen wurde. Alle Atari-Chips sind in VHDL nachgebildet und laufen als **IP-Core** im FPGA. Was sich nicht im FPGA umsetzen lässt (Speicher, Wandler, Audio, Stromversorgung), sitzt als eigener Baustein auf der Platine. Das Board ist komplett Open Source.

## Eckdaten

| | |
|---|---|
| FPGA | Altera Cyclone II, **EP2C35F484** (35.000 Logikzellen, der STE-Core braucht etwa 20.000) |
| Config-Flash | EPCS16 (Core-Speicher, 2 MB) |
| Arbeitsspeicher | SDRAM, bis 14 MB ST-RAM plus 48 MB ALTRAM (je nach Core) |
| TOS-Flash | 64 MBit, davon 4 MB nutzbar in 8 Slots à 512 KB (Auswahl mit SW1) |
| Mikrocontroller | 3 × Atmel AVR, siehe unten |
| Stromversorgung | 7–12 V über Hohlstecker (Plus innen), Netzteil mit etwa 1,5 A; verpolungsgeschützt, Sicherung F1 2,5 AT |
| Platine | 8 Lagen, 234 × 140 mm, max. 27 mm hoch |

## Bausteine

| Baustein | Funktion |
|---|---|
| ADV7125 | Video-DAC mit 3 × 8 Bit; genutzt werden 4 Bit (STE) bzw. 6 Bit pro Farbe, siehe Lötbrücken SJ3–SJ8 |
| CS4299 | AC97-Audio-Codec: Line-In/Out, CD-In, Mikrofon, S/P-DIF |
| AD5302 | 2 × 8-Bit-Audio-DAC über SPI, ersetzt die DACs des STE; die Lautstärke regelt der Codec |
| YM2149-Kanal | im FPGA, verstärkt auf den Lautsprecheranschluss X17 und den Monitorstecker |
| DS1392 | Echtzeituhr; ein Core-Modul macht sie RP5C15-kompatibel |
| DP83848C | Ethernet-PHY, 10/100 MBit (braucht passenden Core und Treiber) |
| MAX3421E | USB-Host-Controller über SPI (bisher ohne Atari-Treiber) |

## Die drei Mikrocontroller

| Controller | Chip | Aufgabe |
|---|---|---|
| System-Controller (IC39) | ATmega16, 8 MHz | Ein/Aus, FPGA-Start, alter Bootloader für TOS über X47 |
| PS/2-Controller (IC36) | ATmega16, 4 MHz | PS/2-Tastatur und -Maus, Tasten SW5/SW6 |
| SDCard-Controller (IC37) | ATmega644, 16 MHz | SD-Karte, darauf läuft die [FPGA-Shell](?p=Dokumentation/fpga-shell) zum Flashen von Core und TOS |

System- und PS/2-Controller laufen mit der Legacy-Firmware und müssen normalerweise nicht angefasst werden. Die FPGA-Shell auf dem SDC-AVR ist optional, macht das Flashen aber viel einfacher, siehe [Suska III-C flashen](?p=Suska_III-C/flashen).

## Cores

Der Original-Core bildet einen **Atari STE** nach: CPU, Blitter, GLUE, MCU, DMA, Shifter, Shadow (LCD), WD1772, MFP 68901, YM2149, ACIA 6850 sowie IDE-, ACSI- und SCSI-Adapter.

Inzwischen gibt es mehrere Varianten:

| Core | Bemerkung |
|---|---|
| STE 68K00 | klassischer STE |
| STE 68K10 | 68000/68010 umschaltbar; zusammen mit EmuTOS und ALTRAM die empfohlene Wahl |
| STE 68K30L | 68030 ohne MMU, nötig für TOS 3.06 |
| Falcon (experimentell) | STE mit Combel und Videl, ohne DSP |

Aktuelle Cores laufen mit 16 MHz und unterstützen bis zu 14 MB ST-RAM und 48 MB ALTRAM. Welches TOS mit welchem Core läuft, steht unter [Tipps](?p=Suska_III-C/tipps).

## Umgang mit dem Board

* Die Platine nicht biegen und keine Querkräfte auf die Stecker ausüben. Sonst können sich Lötstellen unter dem FPGA lösen, und das lässt sich nicht wirtschaftlich reparieren.
* Beim Aufstecken von Programmierkabeln von unten gegenhalten.
* Ohne Gehäuse auf eine isolierende Unterlage stellen. Drahtreste oder Büroklammern können Kurzschlüsse verursachen.

## Unterlagen

* *Benutzerhandbuch Suska-III-C*, Rev. 1.4 (Inventronik, 2013), mit Schaltplan und Bestückungsplänen
* Cores, Sourcen und Releasenotes: [experiment-s.de](http://www.experiment-s.de/en/download/)
