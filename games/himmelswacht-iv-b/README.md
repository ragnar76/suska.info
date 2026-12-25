# Himmelswacht für die Suska-IV-B

Ein Raketenabwehr-Spiel als eigenständiger FPGA-Core: 640 × 480 bei 60 Hz über HDMI (IV-BH), Ton über den Audio-DAC, Steuerung über den AVR. IKBD-Anbindung, Driving-Controller-Modul und Ton stammen aus Ziegelei (`../ziegelei-iv-b`), die IKBD-Anbindung kann jetzt zusätzlich die Maus.

## Laden

Die fertige Konfiguration `HIMMELSWACHT_IV_B.sof` (für die IV-BH) liegt in diesem Ordner und wird im Quartus-Programmer per JTAG geladen. Sie landet nur im FPGA, nach dem Aus- und Einschalten startet die Suska wieder normal. Selbst übersetzen mit Quartus Prime Lite **24.1** (nicht 13.1), Projekt `quartus/HIMMELSWACHT_IV_B.qpf`. Für die IV-BV (VGA) das Generic `HDMI_FORMAT` auf `false` setzen.

## Spielen

Von oben fallen Raketen auf sechs Städte und drei Abschussrampen. Mit dem Fadenkreuz zielen und feuern: Von der nächsten Rampe mit Munition fliegt eine Abfangrakete zum Ziel und explodiert dort. Jede Rakete, die in eine Explosion fliegt, ist abgefangen und explodiert selbst, so gibt es Kettenreaktionen.

| Eingabe | Wirkung |
|---|---|
| Maus | Fadenkreuz, linke Taste feuert |
| Tastatur | Cursortasten, Leertaste feuert |
| Joystick 1 (Buchse X6) | Fadenkreuz, Feuer |
| Driving Controller (an X6) | Drehen bewegt das Fadenkreuz waagerecht, Knopf feuert |

- Abgefangene Rakete: 25 Punkte. Nach jeder Welle: 5 Punkte pro übrige Abfangrakete, 100 pro Stadt. Danach werden die Rampen aufgefüllt (je 10), die nächste Welle hat mehr und schnellere Raketen.
- Ein Einschlag auf einer Rampe vernichtet ihre restliche Munition, auf einer Stadt die Stadt.
- Nach dem Einschalten erscheint das Titelbild mit „PRESS BUTTON TO PLAY“, Feuer startet ein Spiel. Darunter steht „(c) by suska.info“.
- Sind alle Städte zerstört, erscheint „GAME OVER“. Feuer ist dann 3 s gesperrt, danach startet es ein neues Spiel.
- **Bestenliste:** Fünf Plätze mit drei Zeichen. Das Titelbild wechselt nach 7,5 s dorthin. Wer es nach „GAME OVER“ in die Liste schafft, wählt die Zeichen mit Driving Controller, Joystick, Maus oder Cursortasten und bestätigt jedes mit Feuer. Nach 30 s ohne Eingabe gilt der Name, wie er dasteht.
- **Vorführung:** Kommt 15 s lang keine Eingabe (Titelbild, GAME OVER) oder während eines Spiels 60 s lang keine, spielt der Computer vor, mit Ton. Feuer startet ein eigenes Spiel, jede andere Eingabe führt zum Titelbild. Ist die Vorführung zu Ende, kommt wieder das Titelbild. Die Zeit stellt das Generic `IDLE_SEC` ein.
- Oben links die Punkte, in der Mitte die Welle (blinkt in der Pause zwischen zwei Wellen), unter jeder Rampe die Munition.
- Die Maus ist eingeschaltet. Joystick 0 teilt sich beim Atari den Anschluss mit der Maus und wird deshalb nicht gemeldet; Joystick und Driving Controller gehören an X6.
- **Schalter 10 oben:** Ton an, **unten:** stumm.

LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller erkannt, LED4 PLL nicht eingerastet.

- **Geheimnisse:** Ein paar Dinge stehen hier absichtlich nicht. Wer herumprobiert, findet sie.

## Bestenliste auf SD-Karte

1. SD-Karte mit FAT12, FAT16 oder FAT32 formatieren (nicht exFAT, keine GPT-Partitionstabelle).
2. Karte in den großen Slot „SD-Card“ stecken. Unter der Bestenliste steht dann „SD CARD OK NEW FILE“.
3. Beim ersten Eintrag in die Bestenliste legt das Spiel `HIMMELSW.HIG` im Hauptverzeichnis an, danach steht dort „SD CARD OK“. Am Computer ist das eine Textdatei.

| Meldung | Bedeutung |
|---|---|
| NO SD CARD | keine Karte im Slot |
| SD CARD OK NEW FILE | die Datei fehlt noch und wird beim ersten Eintrag angelegt |
| SD CARD OK | Datei geladen, neue Einträge werden gespeichert |
| FILE NOT USABLE | `HIMMELSW.HIG` ist da, aber nicht genau 512 Byte groß, schreibgeschützt oder im Aufbau verändert |
| WRITE PROTECTED | Schieber an der Karte steht auf Schreibschutz |
| SD CARD FULL | kein Platz mehr auf der Karte oder im Hauptverzeichnis |
| NO FAT FORMAT | kein lesbares FAT-Dateisystem |
| SD CARD ERROR | Karte antwortet nicht richtig |

- **Es wird auf jede FAT-Karte im Slot geschrieben**, auch auf eine Atari-Festplattenkarte, wenn ihre erste Partition ein für den PC lesbares FAT hat. Wer das nicht will, nimmt für die Spiele eine eigene Karte oder schiebt den Schreibschutz vor.
- Beim Anlegen kommen erst die Daten, dann die Dateitabelle, zuletzt der Verzeichniseintrag. Danach überschreibt das Spiel nur noch den einen Datensektor der Datei. Eine unbrauchbare Datei gleichen Namens bleibt unangetastet.
- Ohne Karte gilt die Liste bis zum Ausschalten. Kommt eine Karte mit Datei erst später dazu, gilt deren Liste.
- Zum Zurücksetzen die Datei auf der Karte löschen oder die mitgelieferte leere `HIMMELSW.HIG` darüberkopieren.

Module: `rtl/sd_file.vhd` (Karte, FAT, eine Datei laden, anlegen und überschreiben), `rtl/hiscore.vhd` (Liste, Eingabe, Anzeige), `rtl/hs_step.vhd` (macht aus allen Eingaben die Buchstabenschritte).

```bash
python3 sim/test_hiscore.py /tmp/hstest      # ganzes Spiel: Name eingeben, speichern, wieder laden
python3 sim/test_hiscore.py /tmp/hstest neu  # dasselbe mit einer Karte ohne die Datei
```

Die Tests des Kartenteils liegen bei Spinnennetz (`sim/test_sd.py`), die Module sind in allen Spielen gleich.

## Aufbau

- `rtl/ikbd.vhd`: wie in Ziegelei, mit Generic `MOUSE`. Dann schickt es nach dem Reset `0x14 0x08` (Joystick-Ereignisse, relative Maus) statt `0x12 0x14` und wertet Maus-Pakete aus.
- `rtl/drive_input.vhd`: unverändert aus Ziegelei.
- `rtl/sky_sound.vhd`: Ton-Modul mit eigener Tontabelle.
- `rtl/text_overlay.vhd`: Textzeilen (Titel, PRESS BUTTON TO PLAY, GAME OVER, Copyright-Zeile), 5×7-Schrift, in allen sechs Spielen gleich.
- `rtl/serial_div.vhd`: serieller Dividierer für die Steigungen der Flugbahnen.
- `rtl/himmelswacht_iv_b.vhd`:
  - **Spiel-Engine:** Zustandsautomat, der nach jedem Bild einmal alle Schritte abarbeitet (Eingabe, Abschuss, Raketen bewegen, Explosionen, Treffer prüfen, neue Raketen, Wellenende, Punkte in BCD). Positionen in Festkomma mit 6 Nachkommabits, Flugbahnen als Gerade mit Steigung.
  - **Darstellung ohne Bildspeicher:** Während jeder Zeile rechnet `P_PREP` für die nächste Zeile aus, von wo bis wo jede Raketenspur und jede Explosion sie schneidet. Kreise über eine Wurzel-Tabelle. Beim Bildaufbau werden nur noch diese 20 Intervalle verglichen.
  - **Bildaufbau** in zwei Registerstufen, sonst reicht die Zeit bei 25 MHz nicht.
- `rtl/pll_25m.vhd`: 16 MHz → 25,17 MHz.

Belegung: 14.183 Logikelemente (17 %). Timing in allen Ecken erfüllt.

## Simulation

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/serial_div.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/sky_sound.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/hs_step.vhd rtl/himmelswacht_iv_b.vhd sim/tb_himmelswacht.vhd
ghdl -e --std=08 tb_himmelswacht
ghdl -r --std=08 tb_himmelswacht --assert-level=error --stop-time=8000ms
```

Zwei Instanzen mit `SIM_FAST_TICK`. Die erste prüft Titelbild und Start, Cursortasten, Maus, den Abschuss einer Abfangrakete mit Explosion, dass das Spiel ohne Abwehr mit GAME OVER endet, die Sperre danach, den Übergang in die Vorführung und Feuer in der Vorführung. Die zweite geht nach einer Sekunde ohne Eingabe in die Vorführung, dort muss der Computer Welle 3 erreichen. Läuft etliche Minuten.

## Screenshots

`sim/tb_screenshot.vhd` zeichnet zwei Bilder als PPM auf: das Titelbild und eine Szene aus der Vorführung. Das interne Signal `sim_hold` hält dafür `SIM_FAST_TICK` an, damit ein ganzes Bild mit festem Spielstand entsteht. In der Synthese ist es immer `'0'` und fällt weg.

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/serial_div.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/sky_sound.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/hs_step.vhd rtl/himmelswacht_iv_b.vhd sim/tb_screenshot.vhd
ghdl -e --std=08 tb_screenshot
ghdl -r --std=08 tb_screenshot --stop-time=4000ms
convert titel.ppm titel.png; convert spiel.ppm spiel.png
```
