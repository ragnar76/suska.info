Pong
---
description: Pong als eigener FPGA-Core für die Suska-IV-B, gegen den Computer, mit Tastatur, Joystick oder Atari Driving Controller
status: 200
order: 10
siehe: Games/ziegelei, Games/himmelswacht, Dokumentation/quartus_flashen
hinweis: Ein Hobbyprojekt, getestet auf einer Suska-IV-BH (HDMI). Der Core ersetzt den Atari nur bis zum nächsten Ausschalten, am Flash ändert sich nichts.
---
Der Klassiker unter den Videospielen als eigener FPGA-Core für die **Suska-IV-B**. Du spielst rechts, links spielt der Computer. Wer zuerst 9 Punkte hat, gewinnt.

<img src="assets/images/games-pong-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Pong: Titelbild" alt="Schwarzer Bildschirm mit weißer Bande oben und unten und gestrichelter Mittellinie. In der Mitte steht groß PONG, darunter PRESS BUTTON TO PLAY.">

<img src="assets/images/games-pong-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Pong: Vorführung" alt="Pong-Spielfeld in Schwarz-Weiß: links und rechts je ein weißer Schläger, dazwischen der gelbe Ball. Oben stehen die Punkte der beiden Seiten in großen Ziffern.">

## Steuerung

| Eingabe | Wirkung |
|---|---|
| Tastatur | Cursor hoch/runter oder W/S, Leertaste startet |
| Joystick (Joystick 0 oder 1) | hoch/runter, Feuer startet |
| Atari Driving Controller CX20 (Joystick 0 oder 1) | Drehen bewegt den Schläger |

Der Driving Controller wird automatisch erkannt, sobald man ihn dreht. Dann leuchtet LED3. Die Reset-Tasten setzen die Erkennung zurück.

## Spielablauf

* Nach dem Laden erscheint das Titelbild. Leertaste oder Feuer startet ein Spiel.
* Der Computer ist absichtlich nicht perfekt: Er reagiert erst, wenn der Ball fast an der Mitte ist, und zielt bei jedem Ballwechsel ein Stück daneben.
* Der Ball wird mit jedem Schlägertreffer schneller. Wo er den Schläger trifft, bestimmt den Abprallwinkel.
* Am Ende steht „GAME OVER“ mit „YOU WIN“ oder „YOU LOSE“. Ein neues Spiel lässt sich erst nach drei Sekunden starten, damit ein letzter Tastendruck nicht gleich eins beginnt.
* **Vorführung:** Kommt 15 Sekunden lang keine Eingabe (im laufenden Spiel 60 Sekunden), spielt der Computer auf beiden Seiten. Feuer startet ein eigenes Spiel, jede andere Eingabe führt zum Titelbild.
* **Schalter 10** auf dem Board: oben Ton an, unten stumm.

## Download und Laden

Alles steckt in **[pong-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/pong-iv-b.zip)** aus dem aktuellen Release dieser Seite: fertige Konfiguration `PONG_IV_B.sof`, VHDL-Quellen, Quartus-Projekt und Testbench. Den aktuellen Stand gibt es auch im GitHub-Repository unter [games/pong-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/pong-iv-b).

1. [pong-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/pong-iv-b.zip) herunterladen und entpacken.
2. Den USB-Blaster am JTAG-Stecker der Suska anschließen und in Quartus den Programmer öffnen (siehe [Flashen mit Quartus](?p=Dokumentation/quartus_flashen)).
3. Im Programmer den Modus **JTAG** wählen, `PONG_IV_B.sof` hinzufügen und auf **Start** klicken.

Eine `.sof` landet nur im FPGA, nicht im Flash. Nach dem Aus- und Einschalten startet die Suska wieder ganz normal als Atari.

Die `.sof` ist für die **IV-BH** (HDMI) übersetzt. Für eine IV-BV (VGA) im Quartus-Projekt das Generic `HDMI_FORMAT` auf `false` setzen und neu übersetzen. Zum Übersetzen braucht man Quartus Prime Lite 24.1, mit 13.1 geht es nicht.

## Technik

Der Core ist komplett eigenständig und braucht nichts vom Suska-Core. Bild 640 × 480 bei 60 Hz, gerechnet wird einmal pro Bild in der Austastlücke. Tastatur, Joystick und Driving Controller kommen über den System-Controller (AVR) im Atari-IKBD-Protokoll, der Ton über den Audio-DAC des Boards. Der Core belegt etwa 1.700 Logikelemente, das sind rund 2 % des FPGA.
