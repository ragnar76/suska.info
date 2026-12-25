# Spinnennetz für die Suska-IV-B

Ein Schießspiel als eigenständiger FPGA-Core: 640 × 480 bei 60 Hz über HDMI (IV-BH), Ton über den Audio-DAC, Steuerung über den AVR. Gemacht für den Driving Controller: eine Raste ist genau eine Bahn. IKBD-Anbindung mit Maus, Driving-Controller-Modul und Textzeilen stammen aus Lindwurm (`../lindwurm-iv-b`).

## Laden

Die fertige Konfiguration `SPINNENNETZ_IV_B.sof` (für die IV-BH) liegt in diesem Ordner und wird im Quartus-Programmer per JTAG geladen. Selbst übersetzen mit Quartus Prime Lite **24.1** (nicht 13.1), Projekt `quartus/SPINNENNETZ_IV_B.qpf`. Die Konfiguration landet nur im FPGA, nach dem Aus- und Einschalten startet die Suska wieder normal. Für die IV-BV (VGA) das Generic `HDMI_FORMAT` auf `false` setzen.

## Spielen

Du bist eine Spinne am Rand deines Netzes. Das Netz hat 16 Bahnen und wird von vorn gesehen: die Mitte ist weit weg, der Rand ganz nah. Aus der Mitte krabbeln Insekten die Bahnen herauf, du schießt die Bahn hinunter, in der du sitzt.

| Eingabe | Wirkung |
|---|---|
| Driving Controller (an X6) | eine Raste = eine Bahn, links drehen = gegen den Uhrzeigersinn, Knopf feuert |
| Maus | waagerecht bewegen wechselt die Bahn, linke Taste feuert, rechte Taste Netzbeben |
| Tastatur | Cursor links/rechts (oder A/D), Leertaste feuert, B, Return oder Cursor runter: Netzbeben |
| Joystick 1 (Buchse X6) | links/rechts, Feuer, runter = Netzbeben |

- Feuer gehalten schießt laufend, höchstens sechs Schüsse sind unterwegs.
- **Käfer** kriechen geradeaus und spucken ab und zu eine **Giftblase**, die zum Rand fliegt.
- **Hüpfer** springen unterwegs immer wieder in eine Nachbarbahn (ab Welle 2).
- **Kokons** sind langsam; getroffen platzen sie in zwei Käfer in den Nachbarbahnen (ab Welle 3).
- Wer den Rand erreicht, kauert dort **gepanzert** (gelber Rahmen): Schüsse prallen mit einem dumpfen Ton ab. Nach einer Weile springt er in die Nachbarbahn, Bahn für Bahn auf dich zu. **Mitten im Sprung** ist er ohne Panzer: Ein Schuss in der Bahn, aus der er kommt oder in die er springt, erwischt ihn. Am besten also stehen bleiben und feuern, wenn er auf dich zuspringt.
- Landet er in deiner Bahn, oder läufst du selbst in einen kauernden Gegner hinein, ist **sofort** ein Leben weg.
- **Zange:** Läuft schon ein Gegner am Rand, nimmt ein neuer den Weg aus der Gegenrichtung.
- Eine Giftblase, die in deiner Bahn am Rand ankommt, kostet ebenfalls ein Leben.
- **Netzbeben:** zweimal je Welle. Das erste erledigt alle Gegner und Giftblasen, auch die gepanzerten. Das zweite erledigt nur noch einen Gegner, bevorzugt einen am Rand. Die gelben Rauten neben der Wellennummer zeigen, wie viele noch frei sind.
- Punkte: Käfer 150, Hüpfer 200, Kokon 100, Giftblase 25, am Ende jeder Welle 250 × Welle.
- 3 Leben (gelbe Rauten oben rechts), alle 10000 Punkte ein weiteres. Nach einem verlorenen Leben fallen alle gepanzerten Gegner zurück in die Mitte, verlieren ihren Panzer und krabbeln neu herauf; so bleibt keine Welle hängen.
- Eine Welle ist geschafft, wenn keiner mehr nachkommt und kein Gegner mehr im Netz ist; die am Rand verschwinden dann einfach. Dann erscheint „WAVE CLEARED“. Jede Welle hat eine neue Netzform und neue Farben: Kreis, Quadrat, Rinne (offen), Stern, Dreieck, Ebene (offen), Blume, Zacken (offen), dann wieder von vorn. Bei offenen Formen geht es am Ende nicht weiter. Mit jeder Welle kommen mehr Gegner, schneller und dichter.
- Oben links die Punkte, in der Mitte die Welle.
- Nach dem Einschalten erscheint das Titelbild mit „PRESS BUTTON TO PLAY“, Feuer startet ein Spiel. Nach dem letzten Leben erscheint „GAME OVER“, Feuer ist dann 3 s gesperrt. Darunter steht „(c) by suska.info“.
- **Bestenliste:** Fünf Plätze mit drei Zeichen. Das Titelbild wechselt nach 7,5 s dorthin. Wer es nach „GAME OVER“ in die Liste schafft, wählt die Zeichen mit Driving Controller, Joystick, Maus oder Cursortasten und bestätigt jedes mit Feuer. Nach 30 s ohne Eingabe gilt der Name, wie er dasteht.
- **Vorführung:** Kommt 15 s lang keine Eingabe (Titelbild, GAME OVER) oder während eines Spiels 60 s lang keine, spielt der Computer vor, mit Ton. Er zielt auf Gegner im Netz, läuft nie in einen Gegner am Rand, bleibt stehen und feuert, wenn einer daneben kauert, und schießt sonst in Stößen, verliert also irgendwann. Feuer startet ein eigenes Spiel, jede andere Eingabe führt zum Titelbild. Die Zeit stellt das Generic `IDLE_SEC` ein.
- Die Maus ist eingeschaltet. Joystick 0 teilt sich beim Atari den Anschluss mit der Maus und wird deshalb nicht gemeldet; Joystick und Driving Controller gehören an X6.
- **Schalter 10 oben:** Ton an, **unten:** stumm.

LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller erkannt, LED4 PLL nicht eingerastet.

- **Geheimnisse:** Ein paar Dinge stehen hier absichtlich nicht. Wer herumprobiert, findet sie.

## Bestenliste auf SD-Karte

1. SD-Karte mit FAT12, FAT16 oder FAT32 formatieren (nicht exFAT, keine GPT-Partitionstabelle).
2. Karte in den großen Slot „SD-Card“ stecken. Unter der Bestenliste steht dann „SD CARD OK NEW FILE“.
3. Beim ersten Eintrag in die Bestenliste legt das Spiel `SPINNENN.HIG` im Hauptverzeichnis an, danach steht dort „SD CARD OK“. Am Computer ist das eine Textdatei.

| Meldung | Bedeutung |
|---|---|
| NO SD CARD | keine Karte im Slot |
| SD CARD OK NEW FILE | die Datei fehlt noch und wird beim ersten Eintrag angelegt |
| SD CARD OK | Datei geladen, neue Einträge werden gespeichert |
| FILE NOT USABLE | `SPINNENN.HIG` ist da, aber nicht genau 512 Byte groß, schreibgeschützt oder im Aufbau verändert |
| WRITE PROTECTED | Schieber an der Karte steht auf Schreibschutz |
| SD CARD FULL | kein Platz mehr auf der Karte oder im Hauptverzeichnis |
| NO FAT FORMAT | kein lesbares FAT-Dateisystem |
| SD CARD ERROR | Karte antwortet nicht richtig |

- **Es wird auf jede FAT-Karte im Slot geschrieben**, auch auf eine Atari-Festplattenkarte, wenn ihre erste Partition ein für den PC lesbares FAT hat. Wer das nicht will, nimmt für die Spiele eine eigene Karte oder schiebt den Schreibschutz vor.
- Beim Anlegen kommen erst die Daten, dann die Dateitabelle, zuletzt der Verzeichniseintrag. Danach überschreibt das Spiel nur noch den einen Datensektor der Datei. Eine unbrauchbare Datei gleichen Namens bleibt unangetastet.
- Ohne Karte gilt die Liste bis zum Ausschalten. Kommt eine Karte mit Datei erst später dazu, gilt deren Liste.
- Zum Zurücksetzen die Datei auf der Karte löschen oder die mitgelieferte leere `SPINNENN.HIG` darüberkopieren.

Module: `rtl/sd_file.vhd` (Karte, FAT, eine Datei laden, anlegen und überschreiben), `rtl/hiscore.vhd` (Liste, Eingabe, Anzeige).

```bash
python3 sim/test_sd.py /tmp/sdtest           # Kartenteil gegen 26 Abbilder (mkfs.fat, sfdisk, mtools, GHDL)
python3 sim/test_hiscore.py /tmp/hstest      # ganzes Spiel: Name eingeben, speichern, wieder laden
python3 sim/test_hiscore.py /tmp/hstest neu  # dasselbe mit einer Karte ohne die Datei
```

## Aufbau

- `rtl/ikbd.vhd`, `rtl/drive_input.vhd`: unverändert aus Lindwurm (`MOUSE => true`).
- `rtl/text_overlay.vhd`: Textzeilen, Fassung mit 16 Meldungen, dazu SPINNENNETZ (Meldung 12).
- `rtl/sn_sound.vhd`: Ton-Modul mit eigener Tontabelle; einige Töne gleiten in der Tonhöhe.
- `rtl/spinnennetz_iv_b.vhd`:
  - **Bildspeicher:** 640 × 480 Bildpunkte zu 2 Bit (Hintergrund, Netz, Gegner, Spinne/Schüsse; die Farben wechseln je Welle), doppelt. Er ist in 16 Bänke geteilt, Bildpunkt x liegt in Bank x mod 16. So löscht ein Takt 16 Bildpunkte (ein ganzer Puffer in 19 200 Takten), und die Anzeige liest alle Bänke an derselben Adresse zwei Bildpunkte im Voraus. Jede Bank hält beide Puffer in zehn M9K.
  - **Zeichnen:** Mit jedem Bild wird der fertige Puffer angezeigt, der andere gelöscht und neu gezeichnet. Ein Ablauf geht alle Objekte durch (Speichen, Ringe, Spinne, Schüsse, Gegner, Panzerrahmen, Giftblasen, Explosionen). Jedes Objekt ist eine kleine Liste von Linien in Netzkoordinaten: Viertelbahn und Tiefe. Ein Rechenwerk in vier Stufen macht daraus Bildpunkte: Fluchtpunkt + Randpunkt × `TDEP(Tiefe)` / 256 (ein Multiplizierer je Achse). Ein Linienzeichner (Bresenham) schreibt einen Bildpunkt pro Takt, während schon die nächste Linie berechnet wird. Ein Bild braucht in der Simulation rund 26 000 Takte, von 420 000 je Bild.
  - **Netzformen:** `sim/gen_netz.py` erzeugt die Tabellen: je Form 65 Randpunkte (Viertelbahnen) relativ zum Fluchtpunkt, Startbahn der Spinne, offen oder geschlossen, dazu die Tiefentabelle `TDEP`.
  - **Spiel-Engine:** Zustandsautomat nach jedem Bild: Eingabe, Schüsse, Gegner (einer pro Takt), Giftblasen, Treffer (ein Schuss pro Takt gegen alle Gegner), freie Plätze für neue Gegner und geplatzte Kokons, Ziel für die Vorführung, Wellenende, Punkte in BCD.
- `rtl/pll_25m.vhd`: 16 MHz → 25,17 MHz.

Belegung: 13.722 Logikelemente (17 %), 164 M9K-Blöcke (160 für den Bildspeicher), 4 Multiplizierer (9 Bit); Timing in allen Ecken erfüllt.

## Simulation

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/sn_sound.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/spinnennetz_iv_b.vhd sim/tb_spinnennetz.vhd
ghdl -e --std=08 tb_spinnennetz
ghdl -r --std=08 tb_spinnennetz --assert-level=error --stop-time=4000ms
```

Zwei Instanzen mit `SIM_FAST_TICK`. Die erste (`START_LIVES` = 2) prüft Titelbild und Start, Cursortasten, Maus, Driving Controller (drei Rasten nach links = drei Bahnen gegen den Uhrzeigersinn), Treffer mit Dauerfeuer, das erste Netzbeben, ein verlorenes Leben, GAME OVER samt Sperre, die Vorführung danach und Feuer in der Vorführung. Die zweite geht nach einer Sekunde ohne Eingabe in die Vorführung; der Computer muss Punkte machen, und die Vorführung muss enden. Am Ende steht die längste Zeichenzeit eines Bildes.

Diese Testbench läuft lange, weil der Bildspeicher Takt für Takt mitsimuliert wird. Die Regeln am Rand prüft die kürzere `sim/tb_regeln.vhd` (eine Instanz, Spinne bleibt stehen): zweistufiges Netzbeben (erst alle, dann genau einer, bevorzugt am Rand), sofortiger Biss, wenn ein Gegner in der Bahn der Spinne landet, Wellenende trotz Gegnern am Rand und ein Treffer im Sprung.

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/sn_sound.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/spinnennetz_iv_b.vhd sim/tb_regeln.vhd
ghdl -e --std=08 tb_regeln
ghdl -r --std=08 tb_regeln --stop-time=1500ms
```

## Screenshots

`sim/tb_screenshot.vhd` zeichnet zwei Bilder als PPM auf: das Titelbild und eine Szene aus der Vorführung. Das interne Signal `sim_hold` schaltet dafür `SIM_FAST_TICK` ab, dann wird zwei Bilder gewartet (zeichnen, anzeigen) und das dritte aufgezeichnet. In der Synthese ist `sim_hold` immer `'0'` und fällt weg. Die fertigen Bilder stehen auf [suska.info](https://suska.info/) unter „Games“.

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/sn_sound.vhd rtl/sd_file.vhd rtl/hiscore.vhd rtl/spinnennetz_iv_b.vhd sim/tb_screenshot.vhd
ghdl -e --std=08 tb_screenshot
ghdl -r --std=08 tb_screenshot --stop-time=4000ms
convert titel.ppm titel.png; convert spiel.ppm spiel.png
```
