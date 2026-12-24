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
- **Vorführung:** Kommt 15 s lang keine Eingabe (Titelbild, GAME OVER) oder während eines Spiels 60 s lang keine, spielt der Computer vor, mit Ton. Feuer startet ein eigenes Spiel, jede andere Eingabe führt zum Titelbild. Ist die Vorführung zu Ende, kommt wieder das Titelbild. Die Zeit stellt das Generic `IDLE_SEC` ein.
- Oben links die Punkte, in der Mitte die Welle (blinkt in der Pause zwischen zwei Wellen), unter jeder Rampe die Munition.
- Die Maus ist eingeschaltet. Joystick 0 teilt sich beim Atari den Anschluss mit der Maus und wird deshalb nicht gemeldet; Joystick und Driving Controller gehören an X6.
- **Schalter 10 oben:** Ton an, **unten:** stumm.

LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller erkannt, LED4 PLL nicht eingerastet.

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

Belegung: 8.303 Logikelemente (10 %). Timing in allen Ecken erfüllt.

## Simulation

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/serial_div.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/sky_sound.vhd rtl/himmelswacht_iv_b.vhd sim/tb_himmelswacht.vhd
ghdl -e --std=08 tb_himmelswacht
ghdl -r --std=08 tb_himmelswacht --assert-level=error --stop-time=8000ms
```

Zwei Instanzen mit `SIM_FAST_TICK`. Die erste prüft Titelbild und Start, Cursortasten, Maus, den Abschuss einer Abfangrakete mit Explosion, dass das Spiel ohne Abwehr mit GAME OVER endet, die Sperre danach, den Übergang in die Vorführung und Feuer in der Vorführung. Die zweite geht nach einer Sekunde ohne Eingabe in die Vorführung, dort muss der Computer Welle 3 erreichen. Läuft etliche Minuten.

## Screenshots

`sim/tb_screenshot.vhd` zeichnet zwei Bilder als PPM auf: das Titelbild und eine Szene aus der Vorführung. Das interne Signal `sim_hold` hält dafür `SIM_FAST_TICK` an, damit ein ganzes Bild mit festem Spielstand entsteht. In der Synthese ist es immer `'0'` und fällt weg.

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/serial_div.vhd rtl/ikbd.vhd rtl/drive_input.vhd rtl/sky_sound.vhd rtl/himmelswacht_iv_b.vhd sim/tb_screenshot.vhd
ghdl -e --std=08 tb_screenshot
ghdl -r --std=08 tb_screenshot --stop-time=4000ms
convert titel.ppm titel.png; convert spiel.ppm spiel.png
```
