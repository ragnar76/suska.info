# Grenzflug für die Suska-IV-B

Ein seitlich scrollendes Ballerspiel als eigenständiger FPGA-Core: 640 × 480 bei 60 Hz über HDMI (IV-BH), Ton über den Audio-DAC, Steuerung über den AVR. IKBD-Anbindung, Driving-Controller-Modul und Textzeilen stammen aus Himmelswacht (`../himmelswacht-iv-b`), Ton-Modul mit eigener Tontabelle.

## Laden

Die fertige Konfiguration `GRENZFLUG_IV_B.sof` (für die IV-BH) liegt in diesem Ordner und wird im Quartus-Programmer per JTAG geladen. Sie landet nur im FPGA, nach dem Aus- und Einschalten startet die Suska wieder normal. Selbst übersetzen mit Quartus Prime Lite **24.1** (nicht 13.1), Projekt `quartus/GRENZFLUG_IV_B.qpf`. Für die IV-BV (VGA) das Generic `HDMI_FORMAT` auf `false` setzen.

## Spielen

Ein Gleiter verteidigt eine Siedlung am Rand eines 2048 Pixel breiten Tals, das sich endlos wiederholt. Am Boden laufen sechs Siedler. Grüne **Greifer** suchen sich einen Siedler, holen ihn ab und tragen ihn nach oben. Kommt ein Greifer oben an, wird aus ihm ein roter **Jäger**, der direkt auf den Gleiter zufliegt. Wird ein Greifer mit seiner Last abgeschossen, fällt der Siedler: aus geringer Höhe landet er sicher, sonst muss der Gleiter ihn im Flug auffangen und am Boden absetzen.

| Eingabe | Wirkung |
|---|---|
| Tastatur | Cursortasten oder W/A/S/D fliegen, Leertaste schießt, B oder Return zündet eine Druckwelle |
| Joystick 1 (Buchse X6) | fliegen, Feuer schießt |
| Joystick 0 | fliegen, Feuer schießt |
| Driving Controller (an X6) | Drehen bewegt den Gleiter hoch und runter, Knopf schießt; links/rechts über die Tastatur |

- Links/rechts gibt Schub, der Gleiter dreht dann um und die Kamera schiebt ihn auf die andere Bildseite, damit nach vorn mehr zu sehen ist.
- Gegner abgeschossen: 150 Punkte. Siedler aufgefangen oder sicher gelandet: je 250. Nach jeder Welle 100 Punkte pro Siedler, mal Wellennummer (höchstens 5). Alle 10.000 Punkte ein Extraleben.
- Die **Druckwelle** zerstört alle Gegner im Bild. Drei gibt es pro Spiel.
- Sind alle Siedler verloren, gibt es nur noch Jäger. Alle fünf Wellen kommen die Siedler zurück.
- Nach dem Einschalten erscheint das Titelbild mit „PRESS BUTTON TO PLAY“, Feuer startet ein Spiel. Nach einem Treffer steht kurz „GET READY“, nach einer Welle „WAVE CLEARED“. Darunter steht „(c) by suska.info“.
- Sind alle drei Leben verbraucht, erscheint „GAME OVER“. Feuer ist dann 3 s gesperrt, danach startet es ein neues Spiel.
- **Bestenliste:** Fünf Plätze mit drei Zeichen. Das Titelbild wechselt nach 7,5 s dorthin. Wer es nach „GAME OVER“ in die Liste schafft, wählt die Zeichen mit Driving Controller, Joystick oder Cursortasten und bestätigt jedes mit Feuer. Nach 30 s ohne Eingabe gilt der Name, wie er dasteht.
- **Vorführung:** Kommt 15 s lang keine Eingabe (Titelbild, GAME OVER) oder während eines Spiels 60 s lang keine, spielt der Computer vor, mit Ton. Feuer startet ein eigenes Spiel, jede andere Eingabe führt zum Titelbild. Ist die Vorführung zu Ende, kommt wieder das Titelbild. Die Zeit stellt das Generic `IDLE_SEC` ein.
- Oben links die Punkte, in der Mitte der Scanner mit dem ganzen Tal (Rahmen = sichtbarer Ausschnitt), rechts Leben, Druckwellen und Welle.
- **Schalter 10 oben:** Ton an, **unten:** stumm.

LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller erkannt, LED4 PLL nicht eingerastet.

- **Geheimnisse:** Ein paar Dinge stehen hier absichtlich nicht. Wer herumprobiert, findet sie.

## Bestenliste auf SD-Karte

1. SD-Karte mit FAT12, FAT16 oder FAT32 formatieren (nicht exFAT, keine GPT-Partitionstabelle).
2. Karte in den großen Slot „SD-Card“ stecken. Unter der Bestenliste steht dann „SD CARD OK NEW FILE“.
3. Beim ersten Eintrag in die Bestenliste legt das Spiel `GRENZFLU.HIG` im Hauptverzeichnis an, danach steht dort „SD CARD OK“. Am Computer ist das eine Textdatei.

| Meldung | Bedeutung |
|---|---|
| NO SD CARD | keine Karte im Slot |
| SD CARD OK NEW FILE | die Datei fehlt noch und wird beim ersten Eintrag angelegt |
| SD CARD OK | Datei geladen, neue Einträge werden gespeichert |
| FILE NOT USABLE | `GRENZFLU.HIG` ist da, aber nicht genau 512 Byte groß, schreibgeschützt oder im Aufbau verändert |
| WRITE PROTECTED | Schieber an der Karte steht auf Schreibschutz |
| SD CARD FULL | kein Platz mehr auf der Karte oder im Hauptverzeichnis |
| NO FAT FORMAT | kein lesbares FAT-Dateisystem |
| SD CARD ERROR | Karte antwortet nicht richtig |

- **Es wird auf jede FAT-Karte im Slot geschrieben**, auch auf eine Atari-Festplattenkarte, wenn ihre erste Partition ein für den PC lesbares FAT hat. Wer das nicht will, nimmt für die Spiele eine eigene Karte oder schiebt den Schreibschutz vor.
- Beim Anlegen kommen erst die Daten, dann die Dateitabelle, zuletzt der Verzeichniseintrag. Danach überschreibt das Spiel nur noch den einen Datensektor der Datei. Eine unbrauchbare Datei gleichen Namens bleibt unangetastet.
- Ohne Karte gilt die Liste bis zum Ausschalten. Kommt eine Karte mit Datei erst später dazu, gilt deren Liste.
- Zum Zurücksetzen die Datei auf der Karte löschen oder die mitgelieferte leere `GRENZFLU.HIG` darüberkopieren.

Module: `rtl/sd_file.vhd` (Karte, FAT, eine Datei laden, anlegen und überschreiben), `rtl/hiscore.vhd` (Liste, Eingabe, Anzeige), `rtl/hs_step.vhd` (macht aus allen Eingaben die Buchstabenschritte).

```bash
python3 sim/test_hiscore.py /tmp/hstest      # ganzes Spiel: Name eingeben, speichern, wieder laden
python3 sim/test_hiscore.py /tmp/hstest neu  # dasselbe mit einer Karte ohne die Datei
```

Die Tests des Kartenteils liegen bei Spinnennetz (`sim/test_sd.py`), die Module sind in allen Spielen gleich.

## Aufbau

- `rtl/ikbd.vhd`, `rtl/drive_input.vhd`, `rtl/text_overlay.vhd`, `rtl/pll_25m.vhd`: aus Himmelswacht, Maus ausgeschaltet.
- `rtl/gf_sound.vhd`: Ton-Modul mit eigener Tontabelle (Strahl, Treffer, Siedler gepackt/verloren/gerettet, Druckwelle, Extraleben …).
- `rtl/gf_pkg.vhd`: Weltkoordinaten (11 Bit, laufen über), Bitmaps von Gleiter, Greifer, Jäger und Siedler, Höhenprofil der Berge.
- `rtl/grenzflug_iv_b.vhd`:
  - **Spiel-Engine:** Zustandsautomat, der nach jedem Bild einmal alle Schritte abarbeitet (Eingabe, Kamera, Strahlen, Gegner, Siedler, Geschosse, neue Gegner, Wellenende, Bild- und Scannerpositionen, Punkte in BCD). Je Schritt ein Objekt pro Takt.
  - **Darstellung ohne Bildspeicher:** Während jeder Zeile holt `P_PREP` für die nächste Zeile die Bitmap-Zeilen aller sichtbaren Objekte (doppelt groß gezeichnet). Die Berge werden zwei Takte im Voraus aus 64 Stützpunkten interpoliert, die Sterne ziehen mit einem Viertel des Tempos vorbei.
  - **Bildaufbau** in zwei Registerstufen, sonst reicht die Zeit bei 25 MHz nicht.

Belegung: 15.090 Logikelemente (19 %). Timing in allen Ecken erfüllt.

## Simulation

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/gf_pkg.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/gf_sound.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/hs_step.vhd rtl/grenzflug_iv_b.vhd sim/tb_grenzflug.vhd
ghdl -e --std=08 tb_grenzflug
ghdl -r --std=08 tb_grenzflug --assert-level=error
```

Zwei Instanzen mit `SIM_FAST_TICK`. Die erste prüft Titelbild und Start, Steuerung, Umdrehen, den Strahl, die Druckwelle, den Verlust eines Lebens, GAME OVER, den Übergang in die Vorführung und Feuer in der Vorführung. Die zweite geht nach einer Sekunde ohne Eingabe in die Vorführung, dort muss der Computer Punkte machen. Läuft etwa eine Minute.

## Screenshots

`sim/tb_screenshot.vhd` zeichnet zwei Bilder als PPM auf: das Titelbild und eine Szene aus der Vorführung mit Gegnern, Siedler und Strahl. Das interne Signal `sim_hold` hält dafür `SIM_FAST_TICK` an, damit ein ganzes Bild mit festem Spielstand entsteht. In der Synthese ist es immer `'0'` und fällt weg. Die fertigen Bilder liegen in `screenshots/`.

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/gf_pkg.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/gf_sound.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/hs_step.vhd rtl/grenzflug_iv_b.vhd sim/tb_screenshot.vhd
ghdl -e --std=08 tb_screenshot
ghdl -r --std=08 tb_screenshot --stop-time=4000ms
convert titel.ppm titel.png; convert spiel.ppm spiel.png
```
