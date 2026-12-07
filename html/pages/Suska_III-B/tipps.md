Suska III-B Tipps
---
description: Tipps, Tricks und bekannte Probleme beim Suska-III-B und III-BF
status: 200
order: 40
---
Die Tipps stammen größtenteils aus Mails von Udo Matthe (2022 und 2024).

## Floppy-Emulation abschalten

Die Cores mit Floppy-Emulation sind auf dem B-Board **sehr wackelig**. Typische Symptome:

* Laufwerk A: wirkt leer.
* Die Festplatte geht nicht.
* Zwei LEDs blinken abwechselnd.

Udo rät dringend zu einem Core **ohne Floppy** (Dateien mit `noFloppy` im Namen, z. B. `SUSKA-III-B-68K00-noFloppy-2K21A.pof`). Wolfgangs offizielle Releases haben die Floppy aktiviert.

## Von C: booten

* EmuTOS ignoriert den Bootsektor der Festplatte, liest aber den Bootsektor der Floppy. Bei aktiver Floppy-Emulation deshalb während des Startbildschirms **`C`** drücken. Das ist einmal pro Kaltstart nötig, Warmstarts booten dann von C.
* Einfacher ist ein Core ohne Floppy.
* Kommt nach `C` die Meldung „Das Ausgabe-Gerät empfängt keine Daten“, das Board wirklich ausschalten, damit das RAM leer ist und TOS kalt startet. Auch hier hilft ein Core ohne Floppy (Udos Vermutung, keine bestätigte Lösung).

## SD-Karte und HD-Image

* **Die letzten 16 MB der SD-Karte freilassen.** Dort liegen die zwei emulierten Floppys mit je 8 MB. HDDRIVER erkennt die Gigafile des B-Boards und bietet diesen Bereich nicht an, auch beim Core ohne Floppy.
* Wer ein Image in Hatari über die ganze Karte partitioniert, überschreibt diesen Bereich. Images deshalb mindestens 16 MB kleiner als die Karte anlegen. Oder auf dem Board partitionieren und das Image danach in Hatari weiterbearbeiten.
* Die mitgelieferte SD-Karte bootet direkt von C:. Die C-Partition ist TOS- und Windows-kompatibel, Daten kann man also am PC austauschen. Geht die Karte kaputt, stellt man sie aus `Suska-III-B-Drive-C.img` von der Daten-CD wieder her, z. B. mit `dd`.
* HDRUTIL unter EmuTOS: Ältere EmuTOS-Versionen brauchten dafür HDDRIVER. Ein aktuelles EmuTOS kann das selbst, alternativ `C:\SHADOW\SH-ETCUR.PRG` starten.

## TOS und ALTRAM

* **ALTRAM** (16 MB) gibt es nur in den oberen TOS-Slots. Die Angaben dazu, ab welchem Slot, widersprechen sich (Doku: über `1000`, Quellcode: über `0101`). Praxistest: EmuTOS muss 14 MB RAM und 16 MB ALTRAM anzeigen.
* **TOS 2.06 mit ALTRAM** braucht ein kleines Programm im AUTO-Ordner.
* **68K10-Core:** Der CPU-Modus wird über die Adresse gewählt. Ein TOS bei 0xFC0000 läuft immer als 68000, eines bei 0xE00000 als 68010. EmuTOS meldet sich deshalb als 68010.
* **TOS 3.06** mit HDDRIVER auf dem 68K30L-Core: das gepatchte `tos306bf` nehmen. Für FreeMiNT ist EmuTOS besser: stabil, mit ALTRAM und ohne HDDRIVER.
* Seit Core 2K23B (Dezember 2023) erkennt der Core die ROM-Größe automatisch, jedes TOS darf in jedem Slot liegen.

### Eigene TOS-Kollektion bauen

Jeder Slot muss genau 512 KB groß sein, insgesamt höchstens 16 Slots (8 MB):

* TOS 1.x (192 KB): mit 320 KB Nullen auffüllen
* TOS 2.x/3.x (256 KB): mit 256 KB Nullen auffüllen
* EmuTOS (512 KB): passt so

Leere Slots füllt man mit einer 512-KB-Leerdatei. Dann alles mit `cat` aneinanderhängen. Wie man die Kollektion flasht, steht unter [Suska III-B flashen](?p=Suska_III-B/flashen).

## FPGA-Shell

* Beim III-B läuft die Shell nicht dauerhaft. Terminal anschließen, einschalten und **schnell eine Taste drücken**, wenn die Shell dazu auffordert.
* `reset` und danach `#` startet das Board normal. Am ausgeschalteten Board schaltet `#` es ein.
* Ältere B-Firmware bootete nur mit angeschlossener PS/2-Tastatur und -Maus. Neuere Firmware behebt das.
* Meldet `info` nach dem Flashen „Unknown Core“, hilft ein Kaltstart.
* Flashen dauert: Die SD-Karte hängt an Software-SPI und der AVR läuft beim B-Board nur mit 8 MHz.

## Grenzen des B-Boards

* Das FPGA ist zu klein für einen Falcon-Core. Mehr als STE mit 68K30L geht nicht.
* ALTRAM nur 16 MB, Festplatte nur über die Gigafile (kein IDE).
* Der Joystick hängt am Tastatur-AVR, es gibt keine Enhanced-Joystick-Ports.
* Udo empfiehlt eher das III-C oder III-BF.

## III-BF

* Die USB-C-Buchse bricht unter Last leicht ab. Vorsichtig behandeln oder die Versorgung über angelötete Drähte einspeisen.
* Das ALTRAM ist 32 Bit breit, liegt aber im selben Chip wie das ST-RAM und ist daher nicht schneller.
* Die FPGA-Shell läuft dauerhaft, die Tastatur stört nicht.

Siehe auch die [allgemeinen Tipps für alle Suskas](?p=Dokumentation/allgemeine_tipps).
