Suska III-BF
---
description: Das Suska-III-BF: ein III-B mit deutlich größerem FPGA, gebaut in nur zwei Exemplaren
status: 200
order: 20
hinweis: Über das III-BF ist wenig bekannt. Die Angaben stammen aus Mails, Readmes und Core-Projekten. Wer eines der beiden Boards kennt, gerne melden!
---
Das **Suska-III-BF** ist eine Weiterentwicklung des [Suska-III-B](?p=Suska_III-B/hardware). Gebaut wurden nur **zwei Exemplare**, beide für Entwickler.

Der große Unterschied zum III-B ist das **deutlich größere FPGA**. Vermutlich ist das Board sonst weitgehend wie das III-B aufgebaut.

## Was bekannt ist

| | III-B | III-BF |
|---|---|---|
| FPGA | Cyclone III EP3C25 | Cyclone 10 LP 10CL120 (laut Core-Projekt) |
| System-Controller | ATmega644, 8 MHz | ATmega649a, 16 MHz |
| ALTRAM | 16 MB | 32 Bit breit, im selben Chip wie das ST-RAM, daher nicht schneller |
| TOS-Flash | 8 MB, 16 Slots | 8 MB, 16 Slots |
| SD-Karte | am AVR (Gigafile und FPGA-Shell) | zwei µSD-Slots |
| FPGA-Shell | nur beim Einschalten erreichbar | dauerhaft, eigene UARTs |
| Stromversorgung | | USB-C |

Weitere Eigenheiten aus Mails:

* JTAG und Active Serial gibt es nur als Pads für einen Nadeladapter.
* Die USB-C-Buchse bricht unter Last leicht ab. Abhilfe: zwei Drähte zur Einspeisung direkt anlöten.
* Mit dem größeren FPGA passt auch ein Falcon-Core. Die Standard-TOS-Kollektion hat dafür eigene Slots mit TOS 4.04.

## Was davon geblieben ist

Die AVR-Firmware des BF lebt in der [Suska-IV-B](?p=Suska_IV-B/uebersicht) weiter. Deshalb heißt die Firmware der IV-B `system-bf.hex`, und ihre [FPGA-Shell](?p=Dokumentation/fpga-shell) meldet sich als „Suska-III-BF FPGA-Shell“.

## Quellen

* Mails (2022, 2024)
* Firmware-Readmes und [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware)
* Configware 2K20A: Projekte `Suska-III-BF-Core-STE_68K10` und `Suska-III-BF-Core-STE_68K30`
* Releasenotes 2K26A
