Suska IV-B Anschlüsse
---
description: Anschlüsse, Tasten, LEDs und Schalter des Suska-IV-B
status: 200
order: 20
---
Die Suska-IV-B ist ein Falcon-kompatibles Board mit Cyclone-10-FPGA und 64 MB SDRAM. Die Bezeichnungen unten stammen aus dem Bestückungsplan *Suska-IV-B Series-2025.2, Cyclone Edition*.

## Außen

| Anschluss | Bemerkung |
|---|---|
| USB Power (USB-C) | Versorgung mit 5 V, unter 500 mA; Netzteil mit 1,5 A oder mehr empfohlen |
| DVI-Video | Monitoranschluss |
| Joystick | 9-polig (SUB-D) |
| USB (2×, beschriftet *Keyboard* und *Mouse*) | USB-Tastatur und -Maus über die Lightning-Treiber auf der mitgelieferten SD-Karte |
| Line-Out | 3,5-mm-Klinke |
| SD-Card | normal große SD-Karte als Festplatte des Atari, siehe [zwei SD-Slots](#zwei-sd-slots) |
| Config-Schalter 1–10 | durch die Öffnung **sys config** von außen erreichbar, siehe unten |

Die Front- und Rückblende sind aus Kunststoff, damit ein eingebautes Pico W funken kann.

### Zwei SD-Slots

Die IV-B hat **zwei Kartenslots**, die völlig getrennt arbeiten:

| Slot | Wo | Wer greift zu | Wofür | Format |
|---|---|---|---|---|
| **SD-Card** | Bestückungsseite, beschriftet „SD-Card“, normal große SD-Karte | nur der Atari | Festplatte, von der TOS bzw. EmuTOS bootet | Atari-Festplatte, z. B. ein mit Hatari erstelltes Image |
| **AVR-µSD-Slot** | Lötseite, ohne Beschriftung, microSD | nur die [FPGA-Shell](?p=Dokumentation/fpga-shell) (AVR) | `.rbf`-Cores und TOS-Images zum Flashen, [`init.txt`](?p=Dokumentation/fpga-shell#4-automatisch-beim-start-init-txt) | normal FAT16 oder FAT32 |

Die beiden Slots sehen sich gegenseitig nicht. Die Shell kommt nicht an die Festplatte im SD-Card-Slot, und der Atari nicht an die Dateien im AVR-µSD-Slot. Deshalb funktioniert ein mit Hatari erstelltes Image als Festplatte problemlos, während die microSD-Karte für die Shell ganz normal formatiert sein muss.

Weil der AVR-µSD-Slot auf der Lötseite sitzt und keine Beschriftung hat, taucht er im Bestückungsplan der Oberseite nicht auf.

## Innen

Für die inneren Anschlüsse (z. B. zum Flashen) muss man das Gehäuse öffnen: Rückwand abnehmen, Rändelmutter an der Klinkenbuchse abschrauben, Platine nach hinten herausziehen.

| Anschluss | Bemerkung |
|---|---|
| AVR-Debug (3-polig) | UART der [FPGA-Shell](?p=Dokumentation/fpga-shell), 38400 Baud, z. B. mit dem [Downloadadapter](?p=Suska_IV-B/zubehoer#downloadadapter) |
| AVR-ISP (6-polig) | Firmware des System-Controllers flashen |
| AVR-JTAG (10-polig) | **nicht nutzbar**, JTAG ist in den Fuses abgeschaltet |
| Active Serial (10-polig) | USB-Blaster, `.pof` in den Config-Flash |
| JTAG (10-polig) | USB-Blaster, `.sof` direkt ins FPGA |
| UART_MFP, UART_SCC (je 3-polig) | serielle Schnittstellen des Atari (MFP bzw. SCC) |
| PS/2 Option | für die [PS/2-Option](?p=Suska_IV-B/zubehoer#ps-2-option) (Zubehör) |
| Extension | für das [Extension-Board](?p=Suska_IV-B/zubehoer#extension-board) (Zubehör) |
| Pico WIFI (Micro-USB) | internes WLAN mit einem [picoWifi-Modul](?p=Suska_IV-B/zubehoer#wlan) |
| Batterie | Knopfzelle Renata 364, Varta 364 oder kompatibel, für die Uhr |

Der USB-Chip (ISP1164) hat einen Root-Hub mit 4 Ports. Drei davon sind herausgeführt: zwei hinten, einer innen für das picoWifi. Mit den originalen Lightning-Treibern funktionieren nur die zwei hinteren Ports, die Treiber auf der mitgelieferten SD-Karte können alle.

Wie man die Firmware, den Core und das TOS flasht, steht unter [Suska IV-B flashen](?p=Suska_IV-B/flashen).

## Tasten

| Taste | Funktion |
|---|---|
| rechte Taste (PWR/RES) | ca. 2 s halten: ein- bzw. ausschalten; kurz drücken: Reset des Falcon |
| Taste mit kurzem Betätiger (SYSRES) | Reset des FPGA, im Normalbetrieb nicht nötig |

## LEDs (ab Core 2K25B)

| LED | Bedeutung |
|---|---|
| Grün | blinkt beim Einlegen der SD-Karte (langsam = SDSC, mittel = SDHC, schnell = SDXC), danach Dauerlicht = bereit |
| Rot | Zugriff auf die SD-Karte. Blinkt sie im Wechsel mit Grün, liegt ein Zugriffsfehler vor. |
| Blau | Fehler im IP-Core (PLL rastet nicht ein) |
| Gelb | Betriebsanzeige |

Bei älteren Cores sind die Farben vertauscht: Blau ↔ Grün und Gelb ↔ Rot.

## Config-Schalter (1–10)

Die Schalter sitzen hinter der Öffnung **sys config** im Gehäuse. Zum Umstellen muss man das Gehäuse nicht öffnen, ein kleiner Schraubendreher oder Zahnstocher reicht.

| Schalter | Funktion |
|---|---|
| 1–2 | Monitor: `10` = VGA, `01` = RGB, `00` = Monochrom (SM124). Nur bei der IV-B mit VGA-Ausgang. Bei der IV-B mit HDMI/DVI-Ausgang sind die Schalter ab Core 2K26A ohne Funktion, der Core stellt dort fest VGA ein. |
| 3–6 | TOS-Slot binär (Schalter 3 = MSB, Schalter 6 = LSB), 16 Slots à 512 KB |
| 7 | ON = Caches des 68K30 aus |
| 8 | ON = MMU des 68K30 aus |
| 9 | ON = 48 MB ALTRAM an |
| 10 | reserviert |

## Quellen

* [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/Readme.md`, `001_a_first_time_attachment_to_suska-iv-b.md`, `014_howto-usb-subsystem.md`, `015_howto-wifi.md`, Bestückungsplan `Suska-IV-B Series-Cyclone-2025_Toplabels.pdf`
