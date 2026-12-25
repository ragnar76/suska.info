# Pong für die Suska IV-B

Eigenständiger Core ohne Suska-IP. Bild 640×480 @ 60 Hz im HDMI-Format der IV-BH. Für eine IV-BV in `rtl/pong_iv_b.vhd` `HDMI_FORMAT` auf `false` setzen.

## Laden

Die fertige Konfiguration `PONG_IV_B.sof` (für die IV-BH) liegt in diesem Ordner. Im Quartus-Programmer den Modus JTAG wählen, die `.sof` hinzufügen, Start. Sie landet nur im FPGA, nach dem Aus- und Einschalten startet die Suska wieder normal.

Selbst übersetzen: `quartus/PONG_IV_B.qpf` mit **Quartus Prime Lite 24.1** öffnen (nicht 13.1) und kompilieren, das Ergebnis liegt dann in `quartus/output_files/`.

## Spielen

Einzelspieler: **links spielt der Computer, rechts du.**

Der Computer ist absichtlich nicht perfekt: Bei jedem Ballwechsel zielt er zufällig bis zu 48 Pixel daneben (ab 38 verfehlt er den Ball), und er reagiert erst, wenn der Ball fast an der Mitte ist. Einstellbar über die Generics `AI_ERR_MAX` und `AI_REACT_X` in `rtl/pong_iv_b.vhd`.

| Eingabe | Wirkung |
|---|---|
| Tastatur | Cursor hoch/runter oder W/S |
| Joystick (an Joystick 0 oder 1) | hoch/runter |
| Driving Controller (Atari CX20, an Joystick 0 oder 1) | Drehen bewegt den Schläger, 12 Pixel pro Raststufe |

- **Titelbild:** Nach dem Einschalten steht „PONG“ und blinkend „PRESS BUTTON TO PLAY“ auf dem Bildschirm. Darunter steht „(c) by suska.info“.
- **Start:** Leertaste oder Feuerknopf.
- **Demo:** Kommt 15 Sekunden lang keine Eingabe (im laufenden Spiel 60 Sekunden), spielt der Computer auf beiden Seiten, mit Ton. Start beginnt ein richtiges Spiel, jede andere Eingabe führt zurück zum Titelbild, ebenso das Ende des Demo-Spiels. Die Wartezeit steht im Generic `IDLE_SEC`.
- **Game Over:** „GAME OVER“ mit „YOU WIN“ oder „YOU LOSE“, der Punktestand des Gewinners blinkt. Start wirkt erst nach 3 Sekunden, damit ein letzter Tastendruck nicht gleich ein neues Spiel beginnt; dann steht dort „PRESS BUTTON TO PLAY“.
- Der Driving Controller wird automatisch erkannt, sobald er einmal die Stellung „hoch und runter gleichzeitig“ meldet. Ein Joystick kann das nicht. Ab dann zählt an diesem Port nur noch die Drehung, LED3 leuchtet. Vor dem ersten Drehen wirkt er wie ein Joystick: Ruht er gerade auf „hoch“ oder „runter“, wandert der Schläger, bis du kurz drehst. Die Reset-Tasten setzen die Erkennung zurück.
- **Schalter 10 oben:** Ton an, **unten:** stumm.
- Töne: Schläger 480 Hz, Bande 240 Hz, Punkt 160 Hz (länger).
- Wer zuerst 9 Punkte hat, gewinnt.
- Der Ball wird mit jedem Schlägertreffer schneller, bis höchstens 9 Pixel pro Bild. Wo er den Schläger trifft, bestimmt den Abprallwinkel.
- Die Reset-Tasten starten den Core neu.

LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller erkannt, LED4 PLL nicht eingerastet.

- **Geheimnisse:** Ein paar Dinge stehen hier absichtlich nicht. Wer herumprobiert, findet sie.

## Aufbau

- `rtl/ikbd.vhd`: UART zum AVR (7812,5 Baud). Sendet nach dem Start `0x80 0x01` (Reset), danach `0x12` (Maus aus, Joystick 0 frei) und `0x14` (Joystick-Ereignisse). Wertet Scancodes und Joystick-Pakete (`0xFE`/`0xFF`/`0xFD`) aus und überspringt Maus-, Status- und Uhrzeit-Pakete.
- `rtl/pong_iv_b.vhd`: Bildtiming, Spiellogik einmal pro Bild in der Austastlücke, Bildaufbau mit 7-Segment-Punkteanzeige.
- `rtl/text_overlay.vhd`: Textzeilen (Schrift 5×7, groß und klein), gemeinsam mit Ziegelei und Himmelswacht.
- `rtl/pong_sound.vhd`: Rechteck-Töne über den Audio-DAC AD5302. Das Protokoll stammt aus dem Suska-Core (`WF_AUDIO_DAC`, Configware 2K25A, `AUDIO_DAC/wf_audio_dac.vhd`, LGPL): 16-Bit-Wort, MSB zuerst, Kanal in Bit 15, Daten in Bit 11..4, danach ein `LDACn`-Puls. Etwa 24,6 kHz Abtastrate, beide Kanäle gleich.
- `rtl/pll_25m.vhd`: 16 MHz → 25,17 MHz.

Belegung: 2.327 Logikelemente (3 %), eine PLL. Timing in allen Ecken erfüllt.

## Simulation

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/ikbd.vhd rtl/pong_sound.vhd rtl/pong_iv_b.vhd sim/tb_pong.vhd
ghdl -e --std=08 tb_pong
ghdl -r --std=08 tb_pong --assert-level=error --stop-time=3200ms
```

Die Testbench setzt `SIM_FAST_TICK => true`: Das Spiel rechnet dann einmal pro Zeile statt pro Bild, und ein ganzes Spiel läuft in etwa 10 Sekunden durch. Geprüft werden die Kommandos an den AVR, Tastatur, Joystick, Erkennung und beide Drehrichtungen des Driving Controllers, das Überspringen eines Mauspakets, Titelbild nach dem Reset, Demo ohne Eingabe, Start aus der Demo, GAME OVER mit YOU WIN/YOU LOSE und gesperrtem Start, Demo danach und Titelbild nach dem Demo-Spiel, dass das Spiel ohne Bereichsfehler bis 9 Punkte läuft und dass jedes DAC-Wort 16 Bit hat, die Kanäle A/B abwechseln und bei Treffern Ton kommt.

## Screenshots

`sim/tb_screenshot.vhd` zeichnet zwei Bilder als PPM auf: das Titelbild und eine Szene aus der Vorführung. Das interne Signal `sim_hold` hält dafür `SIM_FAST_TICK` an, damit ein ganzes Bild mit festem Spielstand entsteht. In der Synthese ist es immer `'0'` und fällt weg.

```bash
ghdl -a --std=08 sim/pll_25m_sim.vhd rtl/text_overlay.vhd rtl/font_pkg.vhd rtl/secrets.vhd rtl/credits.vhd rtl/ikbd.vhd rtl/pong_sound.vhd rtl/pong_iv_b.vhd sim/tb_screenshot.vhd
ghdl -e --std=08 tb_screenshot
ghdl -r --std=08 tb_screenshot --stop-time=4000ms
convert titel.ppm titel.png; convert spiel.ppm spiel.png
```
