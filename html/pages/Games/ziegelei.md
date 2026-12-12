Ziegelei
---
description: Ziegelei, ein Mauerbrecher-Spiel als eigener FPGA-Core für die Suska-IV-B, mit Tastatur, Joystick oder Atari Driving Controller
status: 200
order: 20
siehe: Games/pong, Games/himmelswacht, Dokumentation/quartus_flashen
hinweis: Ein Hobbyprojekt, getestet auf einer Suska-IV-BH (HDMI). Der Core ersetzt den Atari nur bis zum nächsten Ausschalten, am Flash ändert sich nichts.
---
**Ziegelei** ist ein Mauerbrecher-Spiel als eigener FPGA-Core für die **Suska-IV-B**: Unten ein Schläger, oben eine Mauer aus 6 × 12 Steinen, dazu drei Bälle. Am meisten Spaß macht es mit dem Atari Driving Controller.

<img src="assets/images/games-ziegelei-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Ziegelei: Titelbild" alt="Oben eine bunte Mauer aus sechs Reihen Steinen, unten der Schläger mit dem Ball. In der Mitte steht groß ZIEGELEI, darunter PRESS BUTTON TO PLAY.">

<img src="assets/images/games-ziegelei-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Ziegelei: Vorführung" alt="Ziegelei während der Vorführung: In der bunten Mauer fehlen schon etliche Steine, der Ball fliegt zwischen Mauer und Schläger. Oben links die Punkte, in der Mitte die Nummer der Mauer, rechts die übrigen Bälle.">

## Steuerung

| Eingabe | Wirkung |
|---|---|
| Tastatur | Cursor links/rechts oder A/D, Leertaste schießt ab |
| Joystick (Joystick 0 oder 1) | links/rechts, Feuer |
| Atari Driving Controller CX20 (Joystick 0 oder 1) | Drehen bewegt den Schläger, Knopf schießt ab |

Der Driving Controller wird automatisch erkannt, sobald man ihn dreht. Dann leuchtet LED3.

## Spielablauf

* Nach dem Laden erscheint das Titelbild. Leertaste oder Feuer startet ein Spiel.
* Der Ball liegt zu Beginn und nach jedem Verlust auf dem Schläger. Mit Feuer geht er los.
* Wo der Ball den Schläger trifft, bestimmt den Winkel: in der Mitte steil, an den Enden flach.
* Punkte pro Stein: oberste Reihe 6, unterste Reihe 1. Eine volle Mauer bringt 252 Punkte.
* Alle 12 Steine wird der Ball schneller. Ist die Mauer abgeräumt, kommt eine neue, und der Ball startet schneller (bis Mauer 9).
* Nach dem letzten Ball steht „GAME OVER“. Ein neues Spiel lässt sich erst nach drei Sekunden starten.
* **Vorführung:** Kommt 15 Sekunden lang keine Eingabe (im laufenden Spiel 60 Sekunden), spielt der Computer selbst. Feuer startet ein eigenes Spiel, jede andere Eingabe führt zum Titelbild.
* **Schalter 10** auf dem Board: oben Ton an, unten stumm.

## Download und Laden

Alles steckt in **[ziegelei-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/ziegelei-iv-b.zip)** aus dem aktuellen Release dieser Seite: fertige Konfiguration `ZIEGELEI_IV_B.sof`, VHDL-Quellen, Quartus-Projekt und Testbench. Den aktuellen Stand gibt es auch im GitHub-Repository unter [games/ziegelei-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/ziegelei-iv-b).

1. [ziegelei-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/ziegelei-iv-b.zip) herunterladen und entpacken.
2. Den USB-Blaster am JTAG-Stecker der Suska anschließen und in Quartus den Programmer öffnen (siehe [Flashen mit Quartus](?p=Dokumentation/quartus_flashen)).
3. Im Programmer den Modus **JTAG** wählen, `ZIEGELEI_IV_B.sof` hinzufügen und auf **Start** klicken.

Eine `.sof` landet nur im FPGA, nicht im Flash. Nach dem Aus- und Einschalten startet die Suska wieder ganz normal als Atari.

Die `.sof` ist für die **IV-BH** (HDMI) übersetzt. Für eine IV-BV (VGA) im Quartus-Projekt das Generic `HDMI_FORMAT` auf `false` setzen und neu übersetzen. Zum Übersetzen braucht man Quartus Prime Lite 24.1, mit 13.1 geht es nicht.

## Technik

Der Core ist komplett eigenständig und braucht nichts vom Suska-Core. Bild 640 × 480 bei 60 Hz ohne Bildspeicher: Jeder Pixel wird in dem Moment berechnet, in dem er ausgegeben wird. Die Spielrechnung läuft nach jedem Bild in drei Schritten, weil sie in einem einzigen Takt bei 25 MHz nicht fertig würde. Eingaben kommen über den System-Controller (AVR) im Atari-IKBD-Protokoll, der Ton über den Audio-DAC. Der Core belegt etwa 2.900 Logikelemente, rund 4 % des FPGA.
