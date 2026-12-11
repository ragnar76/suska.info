# Material für die Kategorie „Kuriositäten“

Die Kategorie gibt es seit 12/2026 unter `html/pages/Kuriositaeten/` (III-T, III-BF).
Hier liegt das Rohmaterial dazu, inklusive Details, die nicht auf die Seiten übernommen wurden
(z. B. BF-Fuses). Die Datei ist nicht Teil der Webseite.

## Suska-III-BF

Stand 12/2026 von den Board-Seiten entfernt. Es gab nur **zwei** Exemplare, beide für Entwickler.
Die AVR-Firmware der IV-B stammt vom BF, deshalb meldet sich deren Shell als
„Suska-III-BF FPGA-Shell“ und die Firmware heißt `system-bf.hex`.

Bekannte Daten (vorher auf `Suska_III-B/hardware.md`, `anschluesse.md`, `flashen.md`, `tipps.md`,
`Dokumentation/avr_flashen.md`, `quartus_flashen.md`, Startseite):

| | III-BF |
|---|---|
| FPGA | Intel Cyclone 10 LP, **10CL120** (laut Core-Projekt; Quartus Prime Lite) |
| System-Controller | ATmega649a, 16 MHz, Firmware `bin/suska-bf/system-bf.hex` |
| ALTRAM | 32 Bit breit, im selben Chip wie das ST-RAM, daher nicht schneller |
| TOS-Flash | 8 MB, 16 Slots à 512 KB |
| SD-Karte | 2 µSD-Slots |
| FPGA-Shell | dauerhaft, eigene UARTs (die Tastatur stört nicht) |
| Stromversorgung | USB-C |
| JTAG / Active Serial | nur Pads für einen Nadeladapter |

* Weiterentwicklung des III-B; das FPGA ist groß genug für einen Falcon-Core.
* Die USB-C-Buchse bricht unter Last leicht ab. Abhilfe: zwei Drähte zur Einspeisung direkt anlöten.
* AVR flashen:
  ```
  avrdude -c avrispmkII -p m649 -P usb -F -U f:w:bin/suska-bf/system-bf.hex
  ```
  Fuses: Lock `0x3F`, LFuse `0xEF`, HFuse `0xD7`, EFuse `0xFF`. Der JTAG-Anschluss des AVR ist
  abgeschaltet, weil die Firmware PF7–PF4 selbst nutzt. Eine ältere Firmware-Readme (vor 2025)
  nennt HFuse `0x97` (JTAG an); maßgeblich ist `0xD7`.
* In der Standard-TOS-Kollektion waren die Slots `0111` (tos404bf), `1001` (tos404bf-68k30l),
  `1010` (tos404) und `1110` (etosdebug) nur für das BF gedacht.
* Configware 2K20A enthält die Projekte `Suska-III-BF-Core-STE_68K10` und `-STE_68K30`.
* Releasenotes 2K26A, Known issues: „Suska-III-BF Core 68K00: USB is not working“ und
  „BF-Core-STE-68K00: USB does not work (tested with EmuTOS 1.40)“.
* Quellen: Mails 2022/2024, `refs/gemischt/3-c/Firmware/firmware-readme.txt`, umatthe/suska-firmware.

## Suska-III-T

Angekündigt, aber nie erhältlich.

Laut [experiment-s.de/en/boards/suska-iii-t](http://www.experiment-s.de/en/boards/suska-iii-t/) (Stand 12/2026 noch
online, „in preparation“): T = **Tiny**. Anders als das „Classic“-Board ohne fast alle Original-Schnittstellen,
stattdessen 5× USB und Ethernet für moderne Peripherie. Weiter: 128 MB DDR-RAM, 32 MB Flash-PROM,
2 Micro-SD-Slots, Soundsystem mit Audio-Codec, RTC, Funkchip, Anschluss für LCD-Panel, Touchpanel-fähig,
Erweiterungsstecker für das FPGA-Board.

* Configware 2K20A (experiment-s.de) enthält die Quartus-Projekte `Suska-III-T-Core-F` und
  `Suska-III-T2-Core-F`.
* FPGA laut `Suska-III-T-Core-F.qsf`: Cyclone III **EP3C40F484I7**.
* Weitere Infos (Ankündigung, Datum, geplante Ausstattung) fehlen noch.

## Weitere Kandidaten

* Suska-II (Bestückungsplan auf der Startseite)
* `Suska-Prototype-68K00` und diverse Testboards in Configware 2K20A
