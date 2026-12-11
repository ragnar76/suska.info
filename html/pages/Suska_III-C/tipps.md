Suska III-C Tipps
---
description: Tipps, Tricks und bekannte Probleme beim Suska-III-C
status: 200
order: 40
---
Die Tipps stammen größtenteils aus Mails (2021–2024). Sie beziehen sich auf die Cores ab Ende 2021.

## Welches TOS mit welchem Core?

* **Für den Alltag:** ein aktuelles EmuTOS mit ALTRAM und dem **68K10-Core**. Damit läuft auch FreeMiNT stabil. Der 68K30L-Core ist nicht schneller.
* **ALTRAM und Blitter:** Seit den Cores vom Dezember 2021 arbeitet der Blitter im 32-Bit-Adressraum. Mit passendem EmuTOS laufen 48 MB ALTRAM und Blitter gleichzeitig. Ältere EmuTOS schalten den Blitter ab, sobald sie ALTRAM finden.
* **TOS 2.06 verträgt kein ALTRAM.** Config-Schalter 5 ausschalten. Bei Bomben unter TOS 2.06 ist das das Erste, was man prüfen sollte.
* **TOS 2.06 mit HDDRIVER bootet im 68010-Modus nicht:** Auf den 68000-Modus umschalten oder `NEWDESK.INF` löschen. Mit dem 68K30L-Core tritt das Problem nicht auf.
* **68000- und 68010-Modus** sind beim 68K10-Core gleich schnell. Der Schalter ändert nur den Stackframe bei Exceptions.
* **TOS 3.06** läuft nur mit dem 68K30L-Core und auch nur als gepatchtes `tos306bf`. Eher ein Proof of Concept.
* **68K30L-Core:** 68030-Code läuft, solange keine MMU-Befehle vorkommen. Programme, die eine MMU brauchen (z. B. Outside), laufen nicht.
* **FreeMiNT:** die 68000-Version installieren.
* **TOS bootet nicht?** Config-Schalter 6 prüfen: TOS 1.00–1.04 brauchen Off (0x00FC), TOS 1.62/2.0x und EmuTOS brauchen On (0x00E0).

## Config-Schalter SW4

Seit Dezember 2021 ist die Belegung für alle STE- und Falcon-Cores gleich. Schalter 1 ist der linke, On = 1.

| Schalter | Funktion |
|---|---|
| 1–2 | Video: `11` = 72-Hz-Modi, `10` = VGA Farbe, `01` = RGB-Monitor, `00` = Monochrom bzw. VGA mono (mit SM124 wirkungslos) |
| 3 | 68K10-Core: 68000 bzw. 68010, sonst reserviert |
| 4 | On = 14 MB RAM, Off = 4 MB RAM |
| 5 | On = ALTRAM |
| 6 | On = OS bei 0x00E0, Off = OS bei 0x00FC |

Bewährte Einstellung für VGA, 14 MB und ALTRAM: 1 on, 2 off, 3 on, 4 on, 5 on, 6 on.

<div class="alert alert-warning" role="alert">
Zu Schalter 3 widersprechen sich die Quellen: Im Core-Listing steht „On = 68K00, Off = 68K10“, in einer Mail heißt es, Off aktiviere den 68000-Modus. Im Zweifel am eigenen Board ausprobieren.
</div>

Ältere Cores (vor 12/2021) hatten eine andere Belegung: Schalter 1 = 68000/68010, Schalter 3–2 = Video. Ältere Anleitungen und das Benutzerhandbuch beschreiben diese alte Belegung.

## SD-Karte am SDC-AVR

* **FAT16 oder FAT32, max. 32 GB.** Lange Dateinamen gehen. Manche Karten funktionieren trotzdem nicht, dann eine andere probieren.
* Der Slot sitzt auf der **Platinenunterseite**: Karte mit dem Label nach unten einstecken.
* Bleibt `ls` leer oder kommt `mmc_init Error`: Karte im laufenden Betrieb ziehen, wieder stecken und erneut `ls`. `trace 3` zeigt Debug-Ausgaben.
* Solange der ISP-Programmer steckt, geht die SD-Karte nicht.
* **Hardware-Fix bei hartnäckigen Problemen:** R285 entfernen und R276 brücken (oder nach Wolfgang ca. 330 Ω einsetzen). Das Datensignal DO der Karte darf nicht heruntergeteilt werden, nur CS, DI und SCLK. Außerdem die Lötstelle am 33-Ω-Widerstand prüfen.
* Ist die Lötbrücke **SJ9** offen, ist meist keine Firmware auf dem SDC-AVR.

## Festplatte: IDE und CF

* CF-Slot und IDE-Port hängen an derselben Schnittstelle. Bei Cable Select ist IDE der Master, CF der Slave.
* Bei CF-Problemen zuerst **gar nichts** an den IDE-Port anschließen, auch kein leeres Kabel, und die CF direkt in den Slot stecken.
* Ein HD-Image für CF wird mit Byte-Tausch geschrieben: `dd if=hd.img of=/dev/sdX conv=swab`. Mehr dazu unter [Allgemeine Tipps](?p=Dokumentation/allgemeine_tipps).
* Gigafile (ACSI) am III-C: lief je nach Core mal mehr, mal weniger stabil. Dank IDE/CF braucht man sie aber nicht.

## Serielle Schnittstelle und Fernbedienung

* Die serielle Schnittstelle vorne (RJ45, RS232-Pegel) läuft bei den aktuellen Cores **fest mit 38400 Baud**, egal was die Software einstellt. Kommt nur Datenmüll, das Terminal auf 38400 stellen.
* Mit `etoscli` (EmuTOS, das direkt in die Konsole startet) lässt sich das Board ganz ohne Monitor und Tastatur bedienen.

## Joystick

* Port A ist der hintere Port neben MIDI, der vordere ist Enhanced Joystick Port 1.
* Adapter vom 15-poligen Port auf einen normalen 9-poligen Joystick: 9 → GND (DB9 Pin 8), 10 → Fire (6), 11 → Right (4), 12 → Left (3), 13 → Down (2), 14 → Up (1).
* JagPad abfragen: Pins 2, 3, 4 als Ausgang auf GND schalten, danach sind die Pins 10–14 lesbar.

### SD-Karte am Joystick-Port

Praktisch für den Datenaustausch:

* Breakout-Board mit Levelshifter, z. B. „DEBO MICROSD 2“ von Reichelt. Reine Spannungsteiler funktionieren nicht. Zur Sicherheit ggf. 330 Ω in MISO.
* Braucht einen Core mit Joyport-Patch (in Wolfgangs Cores enthalten).
* Am besten mit einem EmuTOS mit eingebautem MMC/Joystick-SPI-Treiber (von C. Zietz). Dann ist die Karte ein Wechsellaufwerk, und man kann sogar davon booten.
* Der alte Treiber `SDEXTJOY.PRG` hat einen Fehler mit SDHC-Karten und Clustergröße > 1 und muss oft zweimal gestartet werden.

## USB und Netzwerk

* Die USB-Buchse vorne ist für Atari-Software nicht nutzbar, es gibt keinen Treiber für den Chip dahinter.
* Lightning-USB geht über einen Sondercore und eine kleine Hub-Platine am LCD-Port. Die angepassten Treiber liegen unter [umatthe/freemint (Branch USB1164)](https://github.com/umatthe/freemint/tree/USB1164). Damit funktionieren Maus, Tastatur, picoWifi und USB-Stick. Davon gibt es nur Einzelstücke, ein Nachbau ist aber möglich.

## Falcon-Core (experimentell)

`Falcon-c.rbf` ist im Kern ein STE mit Combel und Videl, ohne DSP. EmuTOS erkennt ihn als Falcon, für TOS 4.04 gibt es eine gepatchte Version. Das Bild flimmert etwas, weil das Video-RAM nur 16 Bit breit angebunden ist. Ohne ACSI geht keine Gigafile, der Joystick-SD-Adapter funktioniert.

Laut den [Releasenotes 2K26A](http://download.experiment-s.de/Configware/2K26A/Releasenotes-2K26A.txt) ist die Bildqualität des Falcon-Cores wegen des Platinenlayouts nicht perfekt, und USB funktioniert damit manchmal nicht richtig. Beim **68K00-Core** geht USB gar nicht: Der Core liest zwar das Revisionsregister des USB-Chips, danach gibt es aber keinen weiteren Zugriff.

## Sonstiges

* **Core startet nicht richtig:** Die Cores reagieren empfindlich auf Restzustände im FPGA und im RAM. Strom ganz abziehen und **eine Minute warten**. Das Suska-C braucht lange, bis das RAM seinen Inhalt verliert.
* **Gehäusetaster:** Einen beliebigen Taster parallel zu SW7 anlöten. Dabei zwei Pins nehmen, die nicht 0 Ω zueinander haben, denn im Taster sind je zwei Pins intern verbunden.
* **LCD-Port:** Die LCDs brauchen zusätzliche, teils negative Spannungen, die nicht auf dem Board erzeugt werden. Der Port eignet sich deshalb eher als Experimentier-Userport.
* **Floppy:** Mit SW3-7 (MST_Config) signalisiert man neueren TOS-Versionen ein HD-Laufwerk. Für den Core ist das egal, er fragt das Laufwerk selbst ab.
* Der Sound des Spacer-Arcade-Cores kommt nur am internen Lautsprecheranschluss (X17), nicht am Line-Out.

Siehe auch die [allgemeinen Tipps für alle Suskas](?p=Dokumentation/allgemeine_tipps).
