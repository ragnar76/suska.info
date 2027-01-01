Doom
---
description: Doom auf der Suska-IV-B: ein eigener RISC-V-Rechner im FPGA, auf dem der freigegebene Doom-Quellcode läuft, mit Musik, Effekten und SD-Karte
status: 200
order: 70
siehe: Games/spinnennetz, Games/lindwurm, Suska_IV-B/hardware, Dokumentation/quartus_flashen
hinweis: Ein Hobbyprojekt, getestet auf einer Suska-IV-BH (HDMI). Der Core ersetzt den Atari nur bis zum nächsten Ausschalten, am Flash ändert sich nichts. Doom ist eine Marke von id Software, dieses Projekt hat damit nichts zu tun.
---
**Can it run Doom?** Ja! Anders als die übrigen Spiele hier ist das kein in VHDL geschriebenes Spiel, sondern ein kompletter kleiner Rechner im FPGA der **Suska-IV-B**. Darauf läuft der originale Doom-Quellcode, den id Software vor vielen Jahren unter der GPL freigegeben hat. Mit Atari-Technik hat das nichts zu tun, es nutzt nur das Board.

<img src="assets/images/games-doom-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Freedoom auf der Suska-IV-B: Titelbild" alt="Titelbild von Freedoom Phase 1: ein Kämpfer in grüner Rüstung mit Kettensäge vor rotem Hintergrund, daneben ein Monster mit blauen Hörnern.">

<img src="assets/images/games-doom-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Freedoom auf der Suska-IV-B: Vorführung" alt="Blick durch einen Gang mit braunen Wänden und grauem Steinboden auf mehrere Gegner. Unten die Pistole und die Statusleiste mit Munition, Gesundheit und Gesicht.">

Die Bilder zeigen [Freedoom](https://freedoom.github.io/), freie Spieldaten mit eigenen Levels, Grafiken und Tönen.

## Was du brauchst

Eine SD-Karte mit FAT16 oder FAT32 im großen Slot „SD-Card“ (siehe [zwei SD-Slots](?p=Suska_IV-B/anschluesse#zwei-sd-slots)). Ins Hauptverzeichnis kommen:

* `DOOM.BIN` aus dem Download unten
* mindestens eine Spieldatei bis 30 MB: `freedoom1.wad` oder `freedoom2.wad` von der [Freedoom-Seite](https://freedoom.github.io/download.html), oder die `DOOM.WAD` beziehungsweise `DOOM2.WAD` aus deinem eigenen Doom

Spieldaten sind im Download nicht enthalten. Liegen mehrere Spieldateien auf der Karte, erscheint beim Start eine Auswahl. Das Laden dauert knapp 20 Sekunden.

## Steuerung

| Eingabe | Wirkung |
|---|---|
| Cursortasten, Joystick | gehen und drehen |
| Maus waagerecht | drehen |
| Control, Joystick-Feuer, linke Maustaste | schießen |
| Leertaste, rechte Maustaste | Türen und Schalter |
| `,` und `.` oder Alternate + Cursor | seitwärts gehen |
| Shift | rennen |
| 1 bis 7 | Waffe wählen |
| Tab, Esc | Karte, Menü |
| `*` im Ziffernblock | Bilder pro Sekunde anzeigen |

## Gut zu wissen

* **Tempo:** In der Anfangsdemo von Freedoom sind es auf dem Board 14 bis 35 Bilder pro Sekunde. Große Außenbereiche mit vielen Gegnern sind langsamer. Dann hilft die Minustaste (kleineres Bild) oder F5 (gröbere Grafik).
* **Spielstände** gelten nur bis zum Reset oder Ausschalten. Das Spiel schreibt nie auf die Karte.
* **Musik** klingt wie auf einer frühen PC-Soundkarte mit FM-Synthesizer. Die Lautstärke stellst du im Menü ein.
* Klappt etwas mit der Karte nicht, steht die Ursache in Rot auf dem Bildschirm, zum Beispiel „DOOM.BIN NOT FOUND“.

## Download und Laden

Alles außer den Spieldaten steckt in **[doom-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/doom-iv-b.zip)** aus dem aktuellen Release dieser Seite: fertige Konfiguration `DOOM_IV_B.sof`, `DOOM.BIN`, der vollständige Quellcode und das Quartus-Projekt. Den aktuellen Stand gibt es auch im GitHub-Repository unter [games/doom-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/doom-iv-b).

1. [doom-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/doom-iv-b.zip) herunterladen und entpacken.
2. `DOOM.BIN` und eine Spieldatei auf die SD-Karte kopieren, Karte in den großen Slot stecken.
3. Den USB-Blaster am JTAG-Stecker der Suska anschließen und in Quartus den Programmer öffnen (siehe [Flashen mit Quartus](?p=Dokumentation/quartus_flashen)).
4. Im Programmer den Modus **JTAG** wählen, `DOOM_IV_B.sof` hinzufügen und auf **Start** klicken.

`.sof` und `DOOM.BIN` gehören zusammen. Nach einem Update also immer beide erneuern. Eine `.sof` landet nur im FPGA, nicht im Flash. Nach dem Aus- und Einschalten startet die Suska wieder ganz normal als Atari.

## Technik

* **Prozessor:** VexRiscv, ein freier RISC-V-Core (RV32IM) mit 64,5 MHz und je 16 KB Cache für Befehle und Daten
* **Speicher:** die 64 MB SDRAM des Boards mit eigenem Controller, rund 220 MB pro Sekunde in Blöcken
* **Bild:** 320 × 200 mit 256 Farben aus zwei Bildspeichern im FPGA, auf 640 × 400 verdoppelt
* **Ton:** FM-Synthesizer mit 18 Stimmen für die Musik, dazu acht Kanäle für Effekte
* **Platz:** etwa 5.800 Logikelemente, rund 7 % des FPGA, aber 59 % des internen Speichers

Der Doom-Teil steht unter der GPL 2, VexRiscv unter der MIT-Lizenz. Grundlage der Portierung ist [doomgeneric](https://github.com/ozkl/doomgeneric).
