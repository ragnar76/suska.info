# Ziegelei für die Suska-IV-B

Ein Mauerbrecher-Spiel als eigenständiger FPGA-Core: 640 × 480 bei 60 Hz über HDMI (IV-BH), Ton über den Audio-DAC, Steuerung über den AVR. Gerüst, IKBD-Anbindung und Ton stammen aus Pong (`../pong-iv-b`).

## Laden

Die fertige Konfiguration `ZIEGELEI_IV_B.sof` (für die IV-BH) liegt in diesem Ordner und wird im Quartus-Programmer per JTAG geladen. Sie landet nur im FPGA, nach dem Aus- und Einschalten startet die Suska wieder normal. Selbst übersetzen mit Quartus Prime Lite **24.1** (nicht 13.1), Projekt `quartus/ZIEGELEI_IV_B.qpf`. Für die IV-BV (VGA) das Generic `HDMI_FORMAT` auf `false` setzen.

## Spielen

Unten ein Schläger, oben eine Mauer aus 6 × 12 Steinen. Drei Bälle.

**Ablauf**
- Nach dem Einschalten erscheint das Titelbild mit „ZIEGELEI“ und blinkendem „PRESS BUTTON TO PLAY“. Feuer oder Leertaste startet ein Spiel. Darunter steht „(c) by suska.info“.
- Kommt 15 Sekunden lang keine Eingabe, spielt der Computer selbst (Demo, mit Ton). Im laufenden Spiel geschieht das erst nach 60 Sekunden ohne Eingabe.
  - Die Demo macht absichtlich Fehler, damit sie irgendwann endet. Danach kommt wieder das Titelbild.
  - Feuer startet aus der Demo ein Spiel, jede andere Eingabe führt zum Titelbild.
- Nach dem letzten Ball erscheint „GAME OVER“. Feuer wirkt erst nach 3 Sekunden wieder, dann blinkt „PRESS BUTTON TO PLAY“.
- **Bestenliste:** Fünf Plätze mit drei Zeichen. Das Titelbild wechselt nach 7,5 s dorthin. Wer es nach „GAME OVER“ in die Liste schafft, wählt die Zeichen mit Driving Controller, Joystick oder Cursortasten und bestätigt jedes mit Feuer. Nach 30 s ohne Eingabe gilt der Name, wie er dasteht.
- Die Wartezeit lässt sich über das Generic `IDLE_SEC` ändern.

| Eingabe | Wirkung |
|---|---|
| Tastatur | Cursor links/rechts oder A/D, Leertaste schießt ab |
| Joystick (Joystick 0 oder 1) | links/rechts, Feuer |
| Driving Controller (CX20, Joystick 0 oder 1) | Drehen bewegt den Schläger, 16 Pixel pro Raststufe, Knopf schießt ab |

- Der Ball liegt zu Beginn und nach jedem Verlust auf dem Schläger. Mit Feuer oder Leertaste geht er los.
- Wo der Ball den Schläger trifft, bestimmt den Winkel: Mitte senkrecht, an den Enden flach.
- Punkte pro Stein: oberste Reihe 6, darunter 5 … unterste Reihe 1. Eine volle Mauer bringt 252 Punkte.
- Alle 12 Steine wird der Ball eine Stufe schneller. Ist die Mauer weg, kommt eine neue, der Ball startet dann schneller (Mauer-Nummer oben in der Mitte, bis 9).
- Oben links die Punkte, oben rechts die übrigen Bälle. Nach dem letzten Ball blinken die Punkte.
- Der Driving Controller wird wie in Pong automatisch erkannt (LED3).
- **Schalter 10 oben:** Ton an, **unten:** stumm.
- Töne: Schläger 360 Hz, Wand 220 Hz, Steine je nach Reihe 880 Hz (oben) bis 440 Hz (unten), Ball verloren 110 Hz, Mauer geräumt 1320 Hz.

LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller erkannt, LED4 PLL nicht eingerastet.

- **Geheimnisse:** Ein paar Dinge stehen hier absichtlich nicht. Wer herumprobiert, findet sie.

## Bestenliste auf SD-Karte

1. SD-Karte mit FAT12, FAT16 oder FAT32 formatieren (nicht exFAT, keine GPT-Partitionstabelle).
2. Karte in den großen Slot „SD-Card“ stecken. Unter der Bestenliste steht dann „SD CARD OK NEW FILE“.
3. Beim ersten Eintrag in die Bestenliste legt das Spiel `ZIEGELEI.HIG` im Hauptverzeichnis an, danach steht dort „SD CARD OK“. Am Computer ist das eine Textdatei.

| Meldung | Bedeutung |
|---|---|
| NO SD CARD | keine Karte im Slot |
| SD CARD OK NEW FILE | die Datei fehlt noch und wird beim ersten Eintrag angelegt |
| SD CARD OK | Datei geladen, neue Einträge werden gespeichert |
| FILE NOT USABLE | `ZIEGELEI.HIG` ist da, aber nicht genau 512 Byte groß, schreibgeschützt oder im Aufbau verändert |
| WRITE PROTECTED | Schieber an der Karte steht auf Schreibschutz |
| SD CARD FULL | kein Platz mehr auf der Karte oder im Hauptverzeichnis |
| NO FAT FORMAT | kein lesbares FAT-Dateisystem |
| SD CARD ERROR | Karte antwortet nicht richtig |

- **Es wird auf jede FAT-Karte im Slot geschrieben**, auch auf eine Atari-Festplattenkarte, wenn ihre erste Partition ein für den PC lesbares FAT hat. Wer das nicht will, nimmt für die Spiele eine eigene Karte oder schiebt den Schreibschutz vor.
- Beim Anlegen kommen erst die Daten, dann die Dateitabelle, zuletzt der Verzeichniseintrag. Danach überschreibt das Spiel nur noch den einen Datensektor der Datei. Eine unbrauchbare Datei gleichen Namens bleibt unangetastet.
- Ohne Karte gilt die Liste bis zum Ausschalten. Kommt eine Karte mit Datei erst später dazu, gilt deren Liste.
- Zum Zurücksetzen die Datei auf der Karte löschen oder die mitgelieferte leere `ZIEGELEI.HIG` darüberkopieren.

Module: `rtl/sd_file.vhd` (Karte, FAT, eine Datei laden, anlegen und überschreiben), `rtl/hiscore.vhd` (Liste, Eingabe, Anzeige), `rtl/hs_step.vhd` (macht aus allen Eingaben die Buchstabenschritte).

```bash
python3 sim/test_hiscore.py /tmp/hstest      # ganzes Spiel: Name eingeben, speichern, wieder laden
python3 sim/test_hiscore.py /tmp/hstest neu  # dasselbe mit einer Karte ohne die Datei
```

Die Tests des Kartenteils liegen bei Spinnennetz (`sim/test_sd.py`), die Module sind in allen Spielen gleich.

## Aufbau

- `rtl/ikbd.vhd`: wie in Pong, liefert aber alle Tasten als Vektor `keys(0 to 127)` nach Atari-Scancode. Damit lässt sich jede Taste ohne Änderung am Modul abfragen.
- `rtl/drive_input.vhd`: Joystick-Richtungen beider Ports und Driving-Controller-Erkennung als eigenes Modul, zum Wiederverwenden in weiteren Spielen. Liefert die Drehschritte pro Bild.
- `rtl/ziegel_sound.vhd`: Ton-Modul aus Pong, jetzt mit Tontabelle (`snd_id` 0–15), die Halbperioden rechnet Quartus beim Übersetzen aus.
- `rtl/ziegel_pkg.vhd`: Typ für die BCD-Punkte (auch für die Testbench).
- `rtl/ziegelei_iv_b.vhd`: Bild und Spiel. Die Spielrechnung läuft in drei Takten nach dem Bildende: Schläger, Wände und betroffene Zellen; Steine prüfen und abräumen; Punkte, Tempo, Schläger-Abprall, Ballverlust und Mauerwechsel. In einem einzigen Takt wäre der Pfad für 25 MHz zu lang.
- `rtl/text_overlay.vhd`: Textzeilen (Schrift 5 × 7) für Titel, „PRESS BUTTON TO PLAY“, „GAME OVER“ und die Copyright-Zeile. In allen sechs Spielen gleich.
- `rtl/pll_25m.vhd`: 16 MHz → 25,17 MHz.

Belegung: 8.673 Logikelemente (11 %). Timing in allen Ecken erfüllt.

## Simulation

```bash
ghdl -a --std=08 rtl/ziegel_pkg.vhd sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/ziegel_sound.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/hs_step.vhd rtl/ziegelei_iv_b.vhd sim/tb_ziegelei.vhd
ghdl -e --std=08 tb_ziegelei
ghdl -r --std=08 tb_ziegelei --assert-level=error --stop-time=6000ms
```

Die Testbench läuft zwei Instanzen mit `SIM_FAST_TICK` (Spieltakt pro Zeile). Die erste (mit `IDLE_SEC` = 6) prüft:
- Titelbild, Demo nach Leerlauf, Spielstart mit Feuer aus der Demo.
- Die IKBD-Kommandos, Tastatur, Joystick, Driving Controller und den Abschuss.
- „GAME OVER“ nach drei Bällen samt Feuer-Sperre, Demo nach Leerlauf und den Weg zurück zum Titelbild.

Die zweite spielt mit `AUTOPLAY` fehlerfrei (Schläger folgt dem Ball) und muss eine ganze Mauer mit genau 252 Punkten abräumen. Dauer etwa anderthalb Minuten.

## Screenshots

`sim/tb_screenshot.vhd` zeichnet zwei Bilder als PPM auf: das Titelbild und eine Szene aus der Vorführung. Das interne Signal `sim_hold` hält dafür `SIM_FAST_TICK` an, damit ein ganzes Bild mit festem Spielstand entsteht. In der Synthese ist es immer `'0'` und fällt weg.

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/ziegel_pkg.vhd rtl/text_overlay.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/ziegel_sound.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/hs_step.vhd rtl/ziegelei_iv_b.vhd sim/tb_screenshot.vhd
ghdl -e --std=08 tb_screenshot
ghdl -r --std=08 tb_screenshot --stop-time=4000ms
convert titel.ppm titel.png; convert spiel.ppm spiel.png
```
