# Doom für die Suska-IV-B

Ein eigener Rechner im FPGA der Suska-IV-B, auf dem der originale, von id Software unter der GPL freigegebene Doom-Quellcode läuft: RISC-V-Prozessor mit 86 MHz, 64 MB SDRAM, Grafik, FM-Synthesizer und SD-Karte. Portiert auf Basis von [doomgeneric](https://github.com/ozkl/doomgeneric). Getestet auf einer Suska-IV-BH (HDMI).

Spieldaten sind **nicht** dabei. Frei verfügbar sind die von [Freedoom](https://freedoom.github.io/), alternativ geht die WAD-Datei eines eigenen Doom.

## SD-Karte (großer Slot)

FAT16 oder FAT32, alles ins Hauptverzeichnis:

- `DOOM.BIN` aus diesem Ordner
- mindestens eine Spieldatei (IWAD) bis 30 MB, z. B. `freedoom1.wad`, `freedoom2.wad`, `DOOM.WAD` oder `DOOM2.WAD`

Bei mehreren Spieldateien erscheint eine Auswahl: Cursortasten und Return, Joystick und Feuer oder Zifferntasten. Ohne Eingabe gilt nach 15 Sekunden der erste Eintrag. Das Ladeprogramm erkennt die Spiele am Inhalt und zeigt ihren Titel, der Dateiname ist egal. „NEW“ heißt: neue Ausgabe mit Breitbildern.

### Zusatz-WADs

Liegen Zusatz-WADs (PWAD) im Hauptverzeichnis, zum Beispiel die Master Levels für Doom II, folgt eine zweite Auswahl. Sie zeigt nur, was zum gewählten Spiel passt, und daneben die ersetzten Level. Der erste Eintrag ist „NONE“, also ohne Zusatz. Die erste Liste zeigt nur ganze Spiele, darunter steht, wie viele Zusatz-WADs zum markierten Spiel passen.

- Es geht jeweils eine Zusatz-WAD. Bis 14 MB passt sie immer, größere nur, wenn sie mit dem Spiel zusammen unter 30 MB bleibt.
- Episode 5 (SIGIL, `sigil.wad`, mit The Ultimate Doom) steht im Menü als fünfte Episode, mit eigenem Himmel, eigener Musik und eigenen Bildern.
- Aus `UMAPINFO` werden Levelname, Musik, Himmel und Hintergrund der Auswertung gelesen, der Rest nicht.
- Ersetzt sie nicht das erste Level, kommt man mit dem Cheat `idclev` und der Nummer hin.
- Mit der Shareware-Version von Doom gehen sie nicht.
- DEHACKED-Änderungen und Erweiterungen für andere Engines (Boom, GZDoom) werden nicht unterstützt.

## Spielstände

Speichern und Laden geht wie gewohnt über das Menü oder mit F2 und F3 (F6 und F9 für den Schnellzugriff). Die Spielstände liegen als Dateien im Hauptverzeichnis der Karte, je Spiel mit eigenem Namen: `FREE1SV0.DSG` bis `FREE1SV5.DSG` für Freedoom 1, entsprechend `FREE2…`, `DOOM1…`, `DOOM2…`, `TNT__…` und `PLUTO…`. Mit Zusatz-WAD beginnt der Name mit `X`, gefolgt von einem Kürzel aus dem Inhalt der Datei. Final Doom wird am Inhalt erkannt, der Dateiname ist egal.

- Die Karte muss beim Speichern stecken und der Schreibschutz-Schieber offen sein. Sonst steht der Grund oben auf dem Bildschirm, und der Spielstand gilt nur bis zum Ausschalten.
- Ein neuer Spielstand wird zuerst vollständig in freie Bereiche geschrieben, erst danach wird der alte ersetzt. Fällt dabei der Strom aus, ist der alte oder der neue noch da. Es können belegte Bereiche ohne Datei übrig bleiben, die `fsck` am Computer freigibt.
- FAT12 und exFAT gehen nicht.

## Beenden und Neustart

Strg+Alt+Entf startet jederzeit neu, in der Auswahl, im Spiel und nach einer Fehlermeldung. Das erledigt die Hardware, es geht also auch, wenn das Programm hängt. Nach „Quit Game“ bringt jede Taste (oder Feuer) zurück zur Auswahl.

## Laden

Im Quartus-Programmer den Modus JTAG wählen und `DOOM_IV_B.sof` laden. `.sof` und `DOOM.BIN` gehören zusammen und sollten aus demselben Stand stammen.

## Bedienung

| Eingabe | Wirkung |
|---|---|
| W, A, S, D | gehen, seitwärts gehen |
| Cursortasten, Joystick | gehen, drehen |
| Maus waagerecht | drehen |
| Q, E | vorige, nächste Waffe |
| Control, Joystick-Feuer, linke Maustaste | schießen |
| Leertaste, rechte Maustaste | Türen, Schalter |
| `,` und `.` oder Alternate + Cursor | seitwärts gehen |
| Shift | rennen |
| 1 bis 7 | Waffe |
| Tab, Esc, F1 bis F10 | Karte, Menü, Doom-Funktionen |
| `*` im Ziffernblock | Bilder pro Sekunde anzeigen |

Benutzt man Tastatur und Maus gleichzeitig, kann die Tastatur ausfallen. Die Ursache liegt vermutlich in der AVR-Firmware des Boards. Dann hilft nur, das Board kurz stromlos zu machen.

## Tempo

- Ein Zeichenwerk im FPGA (`rtl/draw.vhd`) malt Wände, Böden und Figuren, bis zu ein Pixel je Takt. Der Prozessor stellt nur Aufträge in eine Warteschlange und rechnet weiter.
- Ein Divisionswerk rechnet neben dem Prozessor her.
- Die häufigsten Routinen stehen schneller in `sw/fast.c`.

Auf dem Board mit `fps.py` gemessen (siehe unten):

| Spiel | Level | Mittel | niedrigster Sekundenwert |
|---|---|---|---|
| The Ultimate Doom | E1M1 | 59,7 | 40,7 |
| The Ultimate Doom | E1M2 | 59,6 | 36,7 |
| Freedoom 1 | E1M1 | 53,0 | 24,1 |

Simulation, gleiche Szenen aus drei Demos von Freedoom 1: 12,0 / 12,6 / 15,2 Bilder pro Sekunde vorher, 29,8 / 33,2 / 40,3 nachher. Die verglichenen Bilder sind identisch.

## Bildrate mitschneiden

Der Stecker UART_MFP gibt einmal pro Sekunde eine Zeile aus, mit 38400 Baud, 8N1, ohne Flusskontrolle:

```
time_s;level;mode;frames;fps;worst_ms
12;E1M1;demo;60;60.0;17.0
```

`mode` ist `demo`, `play` oder `-` (Titel, Auswertung), `worst_ms` das langsamste Bild der Sekunde. Gebraucht wird ein USB-Seriell-Adapter mit 3,3 V. Pin 1 ist TxD des Boards und gehört an RxD des Adapters, Pin 3 ist GND. Pin 2 (RxD) bleibt frei.

```bash
minicom -D /dev/ttyUSB0 -b 38400 -C doom-fps.csv
python3 fps.py doom-fps.csv
```

`fps.py` rechnet je Level Durchschnitt, Minimum, langsamstes Bild und den Zeitanteil unter 59 Bildern pro Sekunde aus.

## Aufbau

- `rtl/`: `soc.vhd` (Speicherplan am Dateianfang), `sdram_ctrl.vhd`, `draw.vhd` (Zeichenwerk), `video.vhd` (Text und 320 x 200 mit 256 Farben, zwei Seiten), `sound.vhd` (FM-Synthesizer mit 18 Stimmen, Effekte, DAC), `spi_sd.vhd`, `uart_tx.vhd`, `ikbd.vhd`, `VexRiscv.v` (Caches auf 16 KB vergrößert)
- `loader/`: Ladeprogramm im ROM, holt `DOOM.BIN` und die WAD-Datei ins SDRAM
- `sw/`: Anpassung von Doom an diesen Rechner, Spielstände in `sd.c` und `fat.c`
- `doomgeneric/`: Doom-Quellcode, unverändert. `sw/build.sh` ändert nur eine Kopie: Episode 5 (`sw/episode5.patch`), höhere feste Grenzen, WASD und Breitbilder
- `sim/`: Simulation des ganzen Systems mit Verilator, `fat_test.c` prüft `sw/fat.c` mit Kartenabbildern auf dem PC
- `quartus/`: Projekt für Quartus Prime Lite 24.1

Der Core belegt 9.384 Logikelemente (12 %) und 78 % des internen Speichers.

## Selbst bauen

Gebraucht werden `gcc-riscv64-unknown-elf` und `picolibc-riscv64-unknown-elf`, für die Simulation dazu GHDL und Verilator (alles als Debian-Pakete).

```bash
bash sw/build.sh        # erzeugt DOOM.BIN, Quartus ist dafür nicht nötig
bash loader/build.sh    # erzeugt rtl/boot.hex, danach das Projekt in quartus/ übersetzen
bash sim/build.sh /tmp/doom-sim
cd /tmp/doom-sim && obj/Vsoc ram <pfad>/DOOM.BIN <pfad>/freedoom1.wad "" 3
```

Der letzte Befehl schreibt drei Bilder (`bild000.ppm` bis `bild002.ppm`) und den Ton (`ton.raw`, 16 Bit stereo, 49769 Hz). Weitere Aufrufe stehen am Anfang von `sim/sim.cpp`.

## Lizenzen

- `doomgeneric/`, `sw/` und `DOOM.BIN`: GNU General Public License, Version 2, siehe `licenses/GPL-2.0-doom.txt`. Der vollständige Quellcode zu `DOOM.BIN` liegt in diesem Ordner.
- `rtl/VexRiscv.v`: MIT-Lizenz, siehe `licenses/VexRiscv.txt`. Quelle: [pythondata-cpu-vexriscv](https://github.com/litex-hub/pythondata-cpu-vexriscv).
- In `DOOM.BIN` und im Ladeprogramm stecken Teile der C-Bibliothek picolibc, siehe `licenses/picolibc.txt`.

Doom ist eine Marke von id Software. Dieses Hobbyprojekt hat mit id Software nichts zu tun.
