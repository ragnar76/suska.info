Suska III-B Anschlüsse
---
description: Anschlüsse, Tasten und Schalter des Suska-III-B
status: 200
order: 20
hinweis: Für das III-B gibt es kein Handbuch wie für das III-C. Diese Seite fasst zusammen, was aus Mails, Readmes und dem Firmware-Repository bekannt ist. Ergänzungen und Fotos sind willkommen!
---
Das Suska-III-B ist ein kompaktes STE-kompatibles Board mit Cyclone-III-FPGA (EP3C25).

## Bekannte Anschlüsse

| Anschluss | Bemerkung |
|---|---|
| Video | VGA bzw. RGB, Modus über Config-Schalter 1–2 |
| PS/2-Tastatur und -Maus | über den System-Controller (AVR) |
| Joystick | hängt am Tastatur-AVR, **keine** Enhanced-Joystick-Ports wie beim III-C |
| SD-Karte (normale Größe) | einziger Kartenslot, am System-Controller: Festplatte (Gigafile) und Dateien für die FPGA-Shell auf derselben Karte |
| UART (3-polig) | Debug-Anschluss der [FPGA-Shell](?p=Dokumentation/fpga-shell), 38400 Baud, für einen USB-TTL-Adapter wie den [Downloadadapter](?p=Suska_III-B/zubehoer#downloadadapter). Mit der Tastatur geteilt. Die Beschriftung auf der Platine ist von einem Bauteil verdeckt. |
| ISP_SYSCTRL | ISP des System-Controllers (ATmega644): Firmware mit einem AVR-ISP-Programmer flashen |
| Active Serial | USB-Blaster bzw. ByteBlaster, `.pof` dauerhaft in den Config-Flash |
| JTAG | USB-Blaster bzw. ByteBlaster, `.sof` direkt ins FPGA |

Beim ISP-Flashen darf keine SD-Karte stecken, weil ISP und SD-Karte dieselben Leitungen nutzen. Wie man flasht, steht unter [Suska III-B flashen](?p=Suska_III-B/flashen).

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

Achtung: Die Codes unterscheiden sich vom III-C! Die Belegung gilt für die aktuellen Cores. Ende 2021 wurden die Config-Schalter neu sortiert, ältere Cores (Daten-CD, 2020) nutzen noch eine andere Belegung, siehe [Flashen](?p=Suska_III-B/flashen#5-config-schalter-des-b-boards).

**Schalter 3–6: TOS-Slot**

Binär, Schalter 3 = MSB, Schalter 6 = LSB, also 16 Slots à 512 KB. Beispiel: Off, Off, On, Off = `1101` = etoscurr. Die Belegung der Standard-Kollektion steht unter [Suska III-B flashen](?p=Suska_III-B/flashen).

## Quellen

* Readme der Daten-CD Suska-III-B (Wolfgang, 2020)
* [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/005_firmware-readme.md`, `006_firmware-userguide.md`
* Mails (2022, 2024)
