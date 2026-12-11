Suska III-C Anschlüsse
---
description: Alle Anschlüsse, Tasten, LEDs, Schalter und Lötbrücken des Suska-III-C
status: 200
order: 20
---
Das Suska-III-C hat fast alle Schnittstellen eines ST/STE und noch einige mehr. Die X-Nummern stehen auf der Platine neben den Steckern. Die vollständigen Pinbelegungen der großen Stecker (ACSI, SCSI, Extension, ROM-Port usw.) stehen im Anhang des *Benutzerhandbuchs Suska-III-C* (Rev. 1.4, Inventronik).

## Frontseite

| Anschluss | Bemerkung |
|---|---|
| Line-Out, Line-In, CD-In, Mikrofon (Klinke) | AC97-Codec CS4299 |
| S/P-DIF In / Out | optisch |
| CF-Karte | **Festplatte** des Atari, als IDE-Laufwerk; bei Cable Select **Slave** |
| SD-Karte (X41) | auf der Platinenunterseite, am SDC-AVR: nur für die [FPGA-Shell](?p=Dokumentation/fpga-shell) (Cores und TOS flashen, `init.txt`) |
| USB | |
| RJ45 seriell | serielle Schnittstelle (Pin 1 = links, von vorne gesehen) |
| LEDs | siehe unten |

## Linke Seite

| Anschluss | Bemerkung |
|---|---|
| MIDI-In (X20), MIDI-Out (X21) | |
| Joyport 1 (X26), Joyport 2 (X25) | STE-kompatibel (15-polig) |

## Rechte Seite

| Anschluss | Bemerkung |
|---|---|
| ROM-Port / Cartridge (X28) | Industriestecker (Samtec TML-120RA), der Originalstecker ist nicht mehr erhältlich |
| Power (X48) | Spannungsversorgung |
| Atari-Tastatur (X23) | für Original-Atari-Tastaturen |
| Ethernet (X34) | |
| PS/2-Maus (X37, grün), PS/2-Tastatur (X40, violett) | |

## Rückseite

| Anschluss | Bemerkung |
|---|---|
| ACSI (X4) | über Pegelwandler 3,3 V ↔ 5 V |
| SCSI (X5) | mit Pegelwandlern und elektronischer Terminierung |
| Atari-Monitor (X9) | 13-polig, wie beim ST, inkl. Audio auf Pin 1 |
| VGA (X8) | für moderne Monitore |
| Floppy (X29) | **15-poliger SUB-D im HD-Format** |
| Drucker (X30) | |
| RS232 (X31) | |

## Auf der Platine

| Anschluss | Bemerkung |
|---|---|
| IDE (X7) | z. B. 2,5″-Festplatte, Kabel möglichst kurz; bei Cable Select **Master** |
| Extension (X27) | wie der Mega-ST-Bus, aber im 1,27-mm-Raster (Samtec TML-132) |
| Speaker (X17) | Pin 1 Audio (Richtung Boardmitte), Pin 2 GND |
| GPO (X18) | Pin 1 GPO, Pin 2 GND |
| ROM-Selects (X22) | Pin 1–7 = ROM0n–ROM6n, Pin 8 = GND; Pin 1 direkt neben dem Extension-Port |
| I2C (X2) | Pin 1 SDA, Pin 3 SCL |
| ALARM (X32) | Uhr: Interrupt – GND – Alarm (von vorne, links nach rechts) |
| AUX1 (X24), AUX2 (X33), AUX3 (X36) | Erweiterungsstecker mit system­spezifischen Signalen |
| LCD (X44) | einfache Mono-LCDs wie im ST-Book/Stacy, 640×400 |
| AUX-USB (X45) | Pin 1/2 = IC39 PA2/PA3, Pin 3 GND |

### Programmier- und Debug-Anschlüsse

| Anschluss | Zweck |
|---|---|
| ISP_SDC (X42) | ISP des SDC-AVR (IC37), hier wird die FPGA-Shell geflasht |
| SDC_DEBUG (X43) | UART der FPGA-Shell: Pin 1 TxD, Pin 2 RxD, Pin 3 GND, z. B. für den [Downloadadapter](?p=Suska_III-C/zubehoer#downloadadapter) |
| ISP_SYSCTRL (X46) | ISP des System-Controllers (IC39) |
| SYSCTRL_DEBUG (X47) | UART des System-Controllers: Pin 1 TxD, Pin 2 RxD, Pin 3 GND |
| ISP_PS2 (X38) | ISP des PS/2-Controllers (IC36) |
| PS2_DEBUG (X39) | UART des PS/2-Controllers |
| ASISP (X3) | Active Serial für ByteBlaster/USB-Blaster (`.pof`) |
| JTAG | links neben ASISP (`.sof`) |

Beim ISP-Kabel auf Pin 1 achten (rote Ader). Wie man flasht, steht unter [Suska III-C flashen](?p=Suska_III-C/flashen).

## Tasten

| Taste | Funktion |
|---|---|
| SW7 (links unten) | kurz: einschalten bzw. Systemreset; ca. 3 s halten: ausschalten |
| SW8 (rechts oben) | Reset des FPGA, außerdem für den alten Bootloader. Im Normalbetrieb nicht nötig. |
| SW5, SW6 | frei, am PS/2-Controller (z. B. für LCD-Kontrast gedacht) |

## LEDs

Von vorne gesehen: 1 = links unten, 2 = links oben, 3 = zweite von links unten usw.

| LED | Bedeutung |
|---|---|
| 1 | Zugriff auf CF-Karte |
| 2 | Zugriff auf 2,5″-Festplatte |
| 3 | Fehler der FPGA-PLLs (fataler Systemfehler) |
| 4 | Zugriff auf SD-Karte |
| 5 | PS/2-Tastatur: Caps Lock |
| 6 | PS/2-Maus erkannt |
| 7 | Betriebsbereit |
| 8 | Bootloader |
| 9 | Ethernet aktiv |
| 10 | Ethernet Link |

## Schalter

| Schalter | Funktion |
|---|---|
| SW1 FLASH_OFFSET | Schalter 2–4 wählen einen der 8 TOS-Slots, Schalter 1 ist frei |
| SW2 SCSI_ID | Schalter 1–3: SCSI-ID des Hostcontrollers (binär, 1 = MSB), Schalter 4: PS/2-Funktion |
| SW3 MST_Config | wie der DIP-Schalter des Mega STE; nur Schalter 7 wird von neueren TOS abgefragt (HD-Floppy) |
| SW4 SYS-Config | Systemeinstellungen, Belegung je Core, siehe [Tipps](?p=Suska_III-C/tipps) |

## Lötbrücken

| Brücke | Funktion | ab Werk |
|---|---|---|
| SJ1, SJ2 | CTS/DCD der MIDI-ACIA auf Masse | geschlossen |
| SJ3–SJ8 | Farbtiefe: 1-2 = 4 Bit pro Farbe (STE), sonst 6 Bit (braucht passenden Core) | 1-2 |
| SJ9 | Takt des SDC-AVR vom FPGA (`SDC_AVR_CLK`) | geschlossen, wenn die FPGA-Shell drauf ist |

Lötbrücken nur bei ausgeschaltetem und vom Strom getrenntem Board ändern.
