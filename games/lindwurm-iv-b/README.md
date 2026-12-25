# Lindwurm für die Suska-IV-B

Ein Schießspiel als eigenständiger FPGA-Core: 640 × 480 bei 60 Hz über HDMI (IV-BH), Ton über den Audio-DAC, Steuerung über den AVR. IKBD-Anbindung mit Maus, Driving-Controller-Modul und Textzeilen stammen aus Himmelswacht (`../himmelswacht-iv-b`).

## Laden

Die fertige Konfiguration `LINDWURM_IV_B.sof` (für die IV-BH) liegt in diesem Ordner und wird im Quartus-Programmer per JTAG geladen. Selbst übersetzen mit Quartus Prime Lite **24.1** (nicht 13.1), Projekt `quartus/LINDWURM_IV_B.qpf`. Die Konfiguration landet nur im FPGA, nach dem Aus- und Einschalten startet die Suska wieder normal. Für die IV-BV (VGA) das Generic `HDMI_FORMAT` auf `false` setzen.

## Spielen

In einer Höhle voller Kristalle windet sich ein Lindwurm von oben nach unten. Stößt er an den Rand oder an einen Kristall, rutscht er eine Reihe tiefer und kehrt um. Unten wehrst du dich mit der Kristallkanone.

| Eingabe | Wirkung |
|---|---|
| Maus | Kanone, linke Taste feuert |
| Tastatur | Cursortasten, Leertaste feuert |
| Joystick 1 (Buchse X6) | Kanone, Feuer |
| Driving Controller (an X6) | Drehen bewegt die Kanone waagerecht, Knopf feuert |

- Die Kanone bewegt sich frei im unteren Bereich (sechs Zellreihen). Feuer gehalten schießt laufend, es ist immer nur ein Schuss unterwegs.
- Jedes getroffene Glied wird zu einem Kristall, der Wurm zerfällt dort in zwei Teile, das Glied dahinter wird zum neuen Kopf.
- Ist der Wurm unten angekommen, kehrt er um und wandert im unteren Bereich weiter. Dann kommen von der Seite einzelne Köpfe dazu.
- Kristalle brauchen drei Treffer, angeschlagene werden kleiner.
- Eine Fledermaus flattert im Zickzack durch den unteren Bereich und frisst Kristalle.
- Punkte: Kopf 100, Glied 10, Kristall zerstört 1, Fledermaus 300, 600 oder 900 (je näher an der Kanone, desto mehr).
- Berührt dich ein Glied oder die Fledermaus, ist ein Leben weg. Danach werden angeschlagene Kristalle wieder ganz (je 5 Punkte), der Rest des Wurms startet neu oben.
- 3 Leben, alle 12000 Punkte ein weiteres (Dreiecke oben rechts).
- Ist der ganze Wurm weg, erscheint „WAVE CLEARED“. Der nächste Wurm ist länger, ab Welle 4 doppelt so schnell, und die Kristalle wechseln die Farbe.
- Oben links die Punkte, in der Mitte die Welle.
- Nach dem Einschalten erscheint das Titelbild mit „PRESS BUTTON TO PLAY“, Feuer startet ein Spiel. Nach dem letzten Leben erscheint „GAME OVER“, Feuer ist dann 3 s gesperrt. Darunter steht „(c) by suska.info“.
- **Bestenliste:** Fünf Plätze mit drei Zeichen. Das Titelbild wechselt nach 7,5 s dorthin. Wer es nach „GAME OVER“ in die Liste schafft, wählt die Zeichen mit Driving Controller, Joystick, Maus oder Cursortasten und bestätigt jedes mit Feuer. Nach 30 s ohne Eingabe gilt der Name, wie er dasteht.
- **Vorführung:** Kommt 15 s lang keine Eingabe (Titelbild, GAME OVER) oder während eines Spiels 60 s lang keine, spielt der Computer vor, mit Ton. Feuer startet ein eigenes Spiel, jede andere Eingabe führt zum Titelbild. Die Zeit stellt das Generic `IDLE_SEC` ein.
- Die Maus ist eingeschaltet. Joystick 0 teilt sich beim Atari den Anschluss mit der Maus und wird deshalb nicht gemeldet; Joystick und Driving Controller gehören an X6.
- Die Maus läuft über den AVR: Er reicht sie als relative IKBD-Mauspakete weiter (auf dem Board getestet).
- **Schalter 10 oben:** Ton an, **unten:** stumm.

LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller erkannt, LED4 PLL nicht eingerastet.

- **Geheimnisse:** Ein paar Dinge stehen hier absichtlich nicht. Wer herumprobiert, findet sie.

## Bestenliste auf SD-Karte

1. SD-Karte mit FAT12, FAT16 oder FAT32 formatieren (nicht exFAT, keine GPT-Partitionstabelle).
2. Karte in den großen Slot „SD-Card“ stecken. Unter der Bestenliste steht dann „SD CARD OK NEW FILE“.
3. Beim ersten Eintrag in die Bestenliste legt das Spiel `LINDWURM.HIG` im Hauptverzeichnis an, danach steht dort „SD CARD OK“. Am Computer ist das eine Textdatei.

| Meldung | Bedeutung |
|---|---|
| NO SD CARD | keine Karte im Slot |
| SD CARD OK NEW FILE | die Datei fehlt noch und wird beim ersten Eintrag angelegt |
| SD CARD OK | Datei geladen, neue Einträge werden gespeichert |
| FILE NOT USABLE | `LINDWURM.HIG` ist da, aber nicht genau 512 Byte groß, schreibgeschützt oder im Aufbau verändert |
| WRITE PROTECTED | Schieber an der Karte steht auf Schreibschutz |
| SD CARD FULL | kein Platz mehr auf der Karte oder im Hauptverzeichnis |
| NO FAT FORMAT | kein lesbares FAT-Dateisystem |
| SD CARD ERROR | Karte antwortet nicht richtig |

- **Es wird auf jede FAT-Karte im Slot geschrieben**, auch auf eine Atari-Festplattenkarte, wenn ihre erste Partition ein für den PC lesbares FAT hat. Wer das nicht will, nimmt für die Spiele eine eigene Karte oder schiebt den Schreibschutz vor.
- Beim Anlegen kommen erst die Daten, dann die Dateitabelle, zuletzt der Verzeichniseintrag. Danach überschreibt das Spiel nur noch den einen Datensektor der Datei. Eine unbrauchbare Datei gleichen Namens bleibt unangetastet.
- Ohne Karte gilt die Liste bis zum Ausschalten. Kommt eine Karte mit Datei erst später dazu, gilt deren Liste.
- Zum Zurücksetzen die Datei auf der Karte löschen oder die mitgelieferte leere `LINDWURM.HIG` darüberkopieren.

Module: `rtl/sd_file.vhd` (Karte, FAT, eine Datei laden, anlegen und überschreiben), `rtl/hiscore.vhd` (Liste, Eingabe, Anzeige), `rtl/hs_step.vhd` (macht aus allen Eingaben die Buchstabenschritte).

```bash
python3 sim/test_hiscore.py /tmp/hstest      # ganzes Spiel: Name eingeben, speichern, wieder laden
python3 sim/test_hiscore.py /tmp/hstest neu  # dasselbe mit einer Karte ohne die Datei
```

Die Tests des Kartenteils liegen bei Spinnennetz (`sim/test_sd.py`), die Module sind in allen Spielen gleich.

## Aufbau

- `rtl/ikbd.vhd`, `rtl/drive_input.vhd`: unverändert aus Himmelswacht (`MOUSE => true`).
- `rtl/text_overlay.vhd`: Textzeilen, neue Fassung mit 16 Meldungen (dazu LINDWURM, WAVE CLEARED, GET READY).
- `rtl/worm_sound.vhd`: Ton-Modul mit eigener Tontabelle.
- `rtl/lindwurm_iv_b.vhd`:
  - **Kristall-RAM:** 40 × 30 Zellen zu 16 × 16 Pixeln, 2 Bit pro Zelle (0 leer, 1–3 Treffer bis zum Zerfall), Adresse Zeile × 64 + Spalte. Zwei Kopien in je einem M9K: eine liest und schreibt das Spiel, aus der anderen liest der Bildaufbau einen Pixel voraus.
  - **Wurm:** bis zu 16 Glieder. Jedes Glied folgt denselben Regeln wie ein Kopf (an jeder Zellgrenze die nächste Zelle prüfen, sonst eine Reihe tiefer und umkehren). Deshalb laufen die Glieder hintereinander her, und ein neuer Kristall mitten im Wurm lenkt den hinteren Teil ab.
  - **Spiel-Engine:** Zustandsautomat nach jedem Bild: Eingabe, Schuss in vier Schritten zu 4 Pixeln, Glieder, Fledermaus, Zusammenstöße, Köpfe von der Seite, Ziel für die Vorführung (ein Glied pro Takt), Wellenende, Punkte in BCD. Neues Kristallfeld und Reparatur laufen Zelle für Zelle durch das RAM.
  - **Bildaufbau** ohne Bildspeicher in drei Registerstufen: Am Zeilenanfang wird festgehalten, welche Glieder die nächste Zeile schneiden. Im Bild werden dann Glieder, Kanone und Fledermaus verglichen, die Bildpunkte kommen aus kleinen Bildern (16 × 16, drei Farben).
- `rtl/pll_25m.vhd`: 16 MHz → 25,17 MHz.

Belegung: 14.377 Logikelemente (18 %), 2 M9K-Blöcke für das Kristallfeld; Timing in allen Ecken erfüllt.

## Simulation

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/worm_sound.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/hs_step.vhd rtl/lindwurm_iv_b.vhd sim/tb_lindwurm.vhd
ghdl -e --std=08 tb_lindwurm
ghdl -r --std=08 tb_lindwurm --assert-level=error --stop-time=6000ms
```

Zwei Instanzen mit `SIM_FAST_TICK`. Die erste (`START_LIVES` = 2) prüft Titelbild und Start, Cursortasten, Maus, dass Dauerfeuer Kristalle anschlägt und Glieder trifft (Punkte, der Wurm zerfällt), ein verlorenes Leben, GAME OVER samt Sperre, die Vorführung danach und Feuer in der Vorführung. Die zweite geht nach einer Sekunde ohne Eingabe in die Vorführung; der Computer muss Punkte machen, und die Vorführung muss enden.

## Screenshots

`sim/tb_screenshot.vhd` zeichnet zwei Bilder als PPM auf: das Titelbild und eine Szene aus der Vorführung (Wurm angeschossen, möglichst mit Fledermaus). Das interne Signal `sim_hold` hält dafür `SIM_FAST_TICK` an. In der Synthese ist es immer `'0'` und fällt weg. Fertige Bilder liegen in `screenshots/`.

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/worm_sound.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/hs_step.vhd rtl/lindwurm_iv_b.vhd sim/tb_screenshot.vhd
ghdl -e --std=08 tb_screenshot
ghdl -r --std=08 tb_screenshot --stop-time=4000ms
convert titel.ppm titel.png; convert spiel.ppm spiel.png
```
