Doom
---
description: Doom auf der Suska-IV-B: ein eigener RISC-V-Rechner im FPGA, auf dem der freigegebene Doom-Quellcode läuft, mit Musik, Effekten, Spielständen und Zusatz-WADs von der SD-Karte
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
* mindestens eine Spieldatei bis 30 MB: `freedoom1.wad` oder `freedoom2.wad` von der [Freedoom-Seite](https://freedoom.github.io/download.html), oder die WAD-Datei aus deinem eigenen Doom (The Ultimate Doom, Doom II, Final Doom)

Spieldaten sind im Download nicht enthalten. Liegen mehrere Spiele auf der Karte, erscheint beim Start eine Auswahl. Das Ladeprogramm erkennt sie am Inhalt und zeigt ihren Titel, der Dateiname ist egal. Große Spieldateien brauchen knapp 20 Sekunden zum Laden.

## Zusatz-WADs

Auch zusätzliche Level laufen, zum Beispiel die Master Levels für Doom II oder SIGIL. Kopiere die WAD-Dateien einfach mit ins Hauptverzeichnis. Nach der Wahl des Spiels erscheint eine zweite Liste mit allem, was dazu passt, und daneben stehen die ersetzten Level.

* Es geht immer eine Zusatz-WAD auf einmal. Bis 14 MB passt sie immer, größere nur, wenn sie mit dem Spiel zusammen unter 30 MB bleibt.
* **SIGIL** (`sigil.wad`) braucht The Ultimate Doom und steht im Menü als fünfte Episode.
* Ersetzt eine WAD nicht das erste Level, kommst du mit dem Cheat `idclev` hin, zum Beispiel `idclev07` für MAP07.
* Mods für andere Engines (Boom, GZDoom) und DEHACKED-Änderungen gehen nicht.

## Steuerung

| Eingabe | Wirkung |
|---|---|
| W, A, S, D | gehen und seitwärts gehen |
| Cursortasten, Joystick | gehen und drehen |
| Maus waagerecht | drehen |
| Control, Joystick-Feuer, linke Maustaste | schießen |
| Leertaste, rechte Maustaste | Türen und Schalter |
| `,` und `.` oder Alternate + Cursor | seitwärts gehen |
| Shift | rennen |
| 1 bis 7 | Waffe wählen |
| Q, E | vorige, nächste Waffe |
| Tab, Esc | Karte, Menü |
| F2, F3 | speichern, laden |
| Strg + Alt + Entf | Neustart, jederzeit |
| `*` im Ziffernblock | Bilder pro Sekunde anzeigen |

## Gut zu wissen

* **Tempo:** Auf dem Board gemessen sind es in den ersten beiden Levels des originalen Doom im Mittel knapp 60 Bilder pro Sekunde, mit kurzen Einbrüchen auf 35 bis 40. Das erste Level von Freedoom ist aufwendiger und schafft im Mittel 53, im schlechtesten Moment 24. Wird es zu langsam, hilft die Minustaste (kleineres Bild) oder F5 (gröbere Grafik).
* **Spielstände** landen als Dateien auf der SD-Karte, je Spiel mit eigenem Namen, zum Beispiel `FREE1SV0.DSG`. Der Schreibschutz-Schieber muss dafür offen sein. Nimm am besten eine eigene Karte und nicht die vom Atari.
* **Beenden:** Nach „Quit Game“ bringt dich jede Taste zurück zur Auswahl.
* **Tastatur und Maus gleichzeitig:** Dabei kann die Tastatur ausfallen. Die Ursache liegt vermutlich in der AVR-Firmware des Boards. Dann hilft nur, das Board kurz stromlos zu machen.
* **Bildrate mitschneiden:** Am Stecker UART_MFP gibt Doom jede Sekunde die Bildrate aus (38400 Baud, 8N1). Das Skript `fps.py` aus dem Download berechnet daraus Durchschnitt und Minimum je Level, die Anleitung steht in der README.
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

* **Prozessor:** VexRiscv, ein freier RISC-V-Core (RV32IM) mit 86 MHz und je 16 KB Cache für Befehle und Daten
* **Speicher:** die 64 MB SDRAM des Boards mit eigenem Controller, rund 220 MB pro Sekunde in Blöcken
* **Bild:** 320 × 200 mit 256 Farben aus zwei Bildspeichern im FPGA, auf 640 × 400 verdoppelt. Ein Zeichenwerk im FPGA malt Wände, Böden und Figuren
* **Ton:** FM-Synthesizer mit 18 Stimmen für die Musik, dazu acht Kanäle für Effekte
* **Platz:** etwa 9.400 Logikelemente, rund 12 % des FPGA, aber 78 % des internen Speichers

Der Doom-Teil steht unter der GPL 2, VexRiscv unter der MIT-Lizenz. Grundlage der Portierung ist [doomgeneric](https://github.com/ozkl/doomgeneric).
