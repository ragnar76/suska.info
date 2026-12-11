Suska IV-B Hardware
---
description: Aufbau und Bausteine des Suska-IV-B
status: 200
order: 10
---
Die Suska-IV-B ist das neueste Board der Reihe, vorgestellt im August 2025 von Wolfgang Förster (Inventronik). Sie bildet einen **Atari Falcon** nach. Sie steckt in einem kleinen Gehäuse und wird über USB-C versorgt. Ein ausführliches Handbuch gibt es bewusst nicht, weil sich Core und Firmware ständig weiterentwickeln. Stattdessen gibt es kurze Howtos im Repository [{SUSKA4}](https://github.com/{SUSKA4}).

## Eckdaten

| | |
|---|---|
| FPGA | Intel/Altera **Cyclone 10 LP** |
| Arbeitsspeicher | SDRAM, 32 Bit breit, 512 MBit (64 MB): 14 MB ST-RAM plus 48 MB ALTRAM |
| TOS-Flash | 8 MB, 16 Slots à 512 KB (Auswahl mit Config-Schalter 3–6) |
| System-Controller | ATmega649, 16 MHz, mit der [FPGA-Shell](?p=Dokumentation/fpga-shell) |
| USB | ISP1164 mit 4-Port-Root-Hub, Lightning-kompatibel |
| WLAN | optional über ein internes picoWifi (Raspberry Pi Pico W) |
| Video | DVI/HDMI (IV-BH); laut Releasenotes gibt es auch eine Variante mit VGA-Ausgang (IV-BV) |
| Uhr | batteriegepuffert, Knopfzelle Renata/Varta 364 |
| Stromversorgung | 5 V über USB-C, unter 500 mA; Netzteil mit 1,5 A oder mehr empfohlen |

## Der Core

Der Falcon-Core enthält CPU, Blitter, MCU, DMA, Shifter/Videl, GLUE, MFP, Sound, ACIA und RTC. Die CPU ist ein **68030 (WF68K30)** mit Caches und MMU, beides über Config-Schalter abschaltbar. Der Core arbeitet mit einem zentralen 16-MHz-Systemtakt, aus dem alle anderen Takte abgeleitet werden.

Ab Werk sind ein aktueller Falcon-Core und EmuTOS installiert. Wichtige Core-Versionen:

| Core | Änderung |
|---|---|
| 2K25B (24.12.2025) | Farben der Front-LEDs getauscht (Grün ↔ Blau, Rot ↔ Gelb) |
| 20260409 | einzelne TOS-Slots tauschbar (`f-erase <slot>`), Boot von SCSI statt ACSI |
| 2K26A (20.06.2026) | PS/2-Geräte frieren bei eingeschaltetem Blitter die Menüs nicht mehr ein; Config-Schalter 1–2 bei HDMI/DVI ohne Funktion |

Die Cores liegen als `.rbf`, `.pof` und `.sof` im Repository unter `Configware/`. Wie man sie einspielt, steht unter [Suska IV-B flashen](?p=Suska_IV-B/flashen).

Ein STE-Core ist nur rudimentär vorhanden. TOS 1.x und 2.x sind deshalb auf der IV-B derzeit nicht sinnvoll. Laut Releasenotes laufen die STE-Cores an HDMI womöglich nicht richtig, weil HDMI eine Mindestauflösung verlangt.

Die IV-B ist Wolfgangs Testplattform. Ihr Cyclone 10 hat rund 80.000 Logikelemente, genug Platz für alle ST-, TT- und Falcon-Maschinen. Der Falcon-Core mit 32-Bit-Bus, ALTRAM, SCSI-Gigafile, USB und WLAN ersetzt dabei den TT. Ein Port auf FPGAs von Efinix (Trion) lässt sich zwar übersetzen, läuft aber noch nicht.

### Lizenz

Der IV-B-Core ist **nicht komplett Open Source**. Frei lizenziert sind die ST/STE-Bausteine (z. B. GLUE, MCU, Shifter, Blitter, MFP, Soundchip) und die CPUs 68K00, 68K10 und 68K30L. Die Falcon-Bausteine Videl, Combel und Falcon-DMA, der SCC, die Gigafile und der volle 68030 mit MMU und Caches gehören dagegen Inventronik. Den 68030 gibt es nur in den fertigen Cores.

## Zubehör

Bei Inventronik gibt es passende Erweiterungen. Alle Details stehen auf der Seite [Zubehör](?p=Suska_IV-B/zubehoer).

* **Extension-Board** für den Extension-Stecker: MIDI, Drucker, Falcon-Gameports, zweiter Joystick
* **PS/2-Option** für PS/2-Tastatur und -Maus
* **Downloadadapter** (USB-Seriell) für die FPGA-Shell
* **WLAN-Modul** (Raspberry Pi Pico W mit picoWifi)

## Unterlagen

* [{SUSKA4}](https://github.com/{SUSKA4}): Howtos (`Documents/`), Firmware, Cores, TOS-Kollektionen und HD-Images
* Schaltplan und Bestückungspläne: `Documents/Suska-IV-B Series-Cyclone-2025.2_*.pdf` im selben Repository
* Downloads: [experiment-s.de](http://www.experiment-s.de/en/download/), Shop: [shop.inventronik.de](https://shop.inventronik.de/)
