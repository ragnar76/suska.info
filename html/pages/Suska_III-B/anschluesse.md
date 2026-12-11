Suska III-B Anschlüsse
---
description: Anschlüsse, Tasten und Schalter des Suska-III-B und III-BF
status: 200
order: 20
hinweis: Für das III-B gibt es kein Handbuch wie für das III-C. Diese Seite fasst zusammen, was aus Mails, Readmes und dem Firmware-Repository bekannt ist. Ergänzungen und Fotos sind willkommen!
---
Das Suska-III-B ist ein kompaktes STE-kompatibles Board mit Cyclone-III-FPGA (EP3C25). Das **III-BF** ist eine Weiterentwicklung mit einem ATmega649a als System-Controller und 32 Bit breitem ALTRAM. Vom BF gibt es nur sehr wenige Exemplare.

## Bekannte Anschlüsse

| Anschluss | Bemerkung |
|---|---|
| Video | VGA bzw. RGB, Modus über Config-Schalter 1–2 |
| PS/2-Tastatur und -Maus | über den System-Controller (AVR) |
| Joystick | hängt am Tastatur-AVR, **keine** Enhanced-Joystick-Ports wie beim III-C |
| SD-Karte (unterer Slot) | am System-Controller: Festplatte (Gigafile) und Dateien für die FPGA-Shell |
| UART (3-polig) | [FPGA-Shell](?p=Dokumentation/fpga-shell), 38400 Baud, z. B. mit dem [Downloadadapter](?p=Suska_III-B/zubehoer#downloadadapter). Beim III-B mit der Tastatur geteilt. |
| AVR-ISP | Firmware des System-Controllers flashen; Beschriftung auf der Platine ist uns nicht bekannt |
| Active Serial / JTAG | für ByteBlaster bzw. USB-Blaster; beim **BF** nur Pads für einen Nadeladapter |

Beim ISP-Flashen darf keine SD-Karte stecken, weil ISP und SD-Karte dieselben Leitungen nutzen. Wie man flasht, steht unter [Suska III-B flashen](?p=Suska_III-B/flashen).

### Besonderheiten des III-BF

* Insgesamt gibt es nur zwei BF-Boards, beide für Entwickler.
* zwei µSD-Slots und eigene UARTs, die FPGA-Shell läuft dauerhaft
* Stromversorgung über USB-C. Die Buchse bricht unter Last leicht ab. Abhilfe: zwei Drähte zur Einspeisung direkt anlöten.
* JTAG und Active Serial nur als Pads für einen Nadeladapter

## Tasten

| Taste | Funktion |
|---|---|
| lange Taste, kurz drücken | ein- bzw. ausschalten |
| kurze Taste, kurz drücken | Systemreset (normalerweise nicht nötig) |

In der FPGA-Shell schaltet `reset` das Board aus und die Taste `#` am Terminal wieder ein.

## Config-Schalter 1–6

Schalter 1 ist der linke. Die Schalter sind gegen Masse geschaltet, deshalb gilt: **On = 0, Off = 1**.

**Schalter 1–2: Videomodus**

| Pegel 1–2 | Modus |
|---|---|
| 11 | RGB-Farbmonitor (15 kHz @ 50 Hz) |
| 10 | VGA-Farbmonitor (31 kHz @ 50 Hz) |
| 01 | 72-Hz-kompatible Modi (35 kHz) |
| 00 | Monochrom bzw. VGA monochrom |

Achtung: Die Codes unterscheiden sich vom III-C! Sehr alte Cores (2020) hatten außerdem noch eine andere Belegung.

**Schalter 3–6: TOS-Slot**

Binär, Schalter 3 = MSB, Schalter 6 = LSB, also 16 Slots à 512 KB. Beispiel: Off, Off, On, Off = `1101` = etoscurr. Die Belegung der Standard-Kollektion steht unter [Suska III-B flashen](?p=Suska_III-B/flashen).

## Quellen

* Readme der Daten-CD Suska-III-B (Wolfgang, 2020)
* [umatthe/suska4](https://github.com/umatthe/suska4): `Documents/005_firmware-readme.md`, `006_firmware-userguide.md`
* Mails (2022, 2024)
