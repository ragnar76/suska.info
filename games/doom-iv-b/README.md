# Doom für die Suska-IV-B

Ein eigener Rechner im FPGA der Suska-IV-B, auf dem der originale, von id Software unter der GPL freigegebene Doom-Quellcode läuft: RISC-V-Prozessor mit 64,5 MHz, 64 MB SDRAM, Grafik, FM-Synthesizer und SD-Karte. Portiert auf Basis von [doomgeneric](https://github.com/ozkl/doomgeneric). Getestet auf einer Suska-IV-BH (HDMI).

Spieldaten sind **nicht** dabei. Frei verfügbar sind die von [Freedoom](https://freedoom.github.io/), alternativ geht die WAD-Datei eines eigenen Doom.

## SD-Karte (großer Slot)

FAT16 oder FAT32, alles ins Hauptverzeichnis:

- `DOOM.BIN` aus diesem Ordner
- mindestens eine Spieldatei (IWAD) bis 30 MB, z. B. `freedoom1.wad`, `freedoom2.wad`, `DOOM.WAD` oder `DOOM2.WAD`

Bei mehreren Spieldateien erscheint eine Auswahl (Zifferntasten, nach 15 Sekunden startet die erste). Das Spiel schreibt nie auf die Karte. Spielstände liegen im Arbeitsspeicher und gelten bis Reset oder Ausschalten.

## Laden

Im Quartus-Programmer den Modus JTAG wählen und `DOOM_IV_B.sof` laden. `.sof` und `DOOM.BIN` gehören zusammen und sollten aus demselben Stand stammen.

## Bedienung

| Eingabe | Wirkung |
|---|---|
| Cursortasten, Joystick | gehen, drehen |
| Maus waagerecht | drehen |
| Control, Joystick-Feuer, linke Maustaste | schießen |
| Leertaste, rechte Maustaste | Türen, Schalter |
| `,` und `.` oder Alternate + Cursor | seitwärts gehen |
| Shift | rennen |
| 1 bis 7 | Waffe |
| Tab, Esc, F1 bis F10 | Karte, Menü, Doom-Funktionen |
| `*` im Ziffernblock | Bilder pro Sekunde anzeigen |

## Aufbau

- `rtl/`: `soc.vhd` (Speicherplan am Dateianfang), `sdram_ctrl.vhd`, `video.vhd` (Text und 320 x 200 mit 256 Farben, zwei Seiten), `sound.vhd` (FM-Synthesizer mit 18 Stimmen, Effekte, DAC), `spi_sd.vhd`, `ikbd.vhd`, `VexRiscv.v` (Caches auf 16 KB vergrößert)
- `loader/`: Ladeprogramm im ROM, holt `DOOM.BIN` und die WAD-Datei ins SDRAM
- `sw/`: Anpassung von Doom an diesen Rechner
- `doomgeneric/`: Doom-Quellcode, unverändert
- `sim/`: Simulation des ganzen Systems mit Verilator
- `quartus/`: Projekt für Quartus Prime Lite 24.1

Der Core belegt 5.794 Logikelemente (7 %) und 59 % des internen Speichers.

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
