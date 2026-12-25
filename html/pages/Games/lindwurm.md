Lindwurm
---
description: Lindwurm, ein Schießspiel als eigener FPGA-Core für die Suska-IV-B, mit Maus, Tastatur, Joystick oder Atari Driving Controller
status: 200
order: 50
siehe: Games/grenzflug, Games/himmelswacht, Games/spinnennetz, Dokumentation/quartus_flashen
hinweis: Ein Hobbyprojekt, getestet auf einer Suska-IV-BH (HDMI). Der Core ersetzt den Atari nur bis zum nächsten Ausschalten, am Flash ändert sich nichts.
---
**Lindwurm** ist ein Schießspiel als eigener FPGA-Core für die **Suska-IV-B**. In einer Höhle voller Kristalle windet sich ein Wurm aus vielen Gliedern von oben nach unten. Unten wehrst du dich mit der Kristallkanone. Jedes getroffene Glied wird zu einem Kristall, und der Wurm zerfällt dort in zwei Teile. Am besten spielt es sich mit der Maus.

<img src="assets/images/games-lindwurm-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Lindwurm: Titelbild" alt="Dunkle Höhle mit verstreuten türkisen Kristallen. In der Mitte steht groß LINDWURM, darunter PRESS BUTTON TO PLAY und (c) by suska.info.">

<img src="assets/images/games-lindwurm-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Lindwurm: Vorführung" alt="Lindwurm während der Vorführung: Oben rechts kriecht ein grüner Wurm mit goldenem Kopf zwischen den türkisen Kristallen, einige Kristalle sind schon angeschlagen und kleiner. Unten fliegt eine violette Fledermaus, ganz unten steht die Kanone und schießt nach oben.">

## Steuerung

| Eingabe | Wirkung |
|---|---|
| Maus | Kanone, linke Taste feuert |
| Tastatur | Cursortasten, Leertaste feuert |
| Joystick (Joystick 1) | Kanone, Feuer |
| Atari Driving Controller CX20 (Joystick 1) | Drehen bewegt die Kanone waagerecht, Knopf feuert |

Weil die Maus eingeschaltet ist, meldet der System-Controller Joystick 0 nicht. Joystick und Driving Controller gehören deshalb an Joystick 1.

## Spielablauf

* Nach dem Laden erscheint das Titelbild. Feuer startet ein Spiel.
* Die Kanone bewegt sich frei im unteren Bereich. Hältst du Feuer gedrückt, schießt sie laufend, aber es ist immer nur ein Schuss unterwegs.
* Stößt der Wurm an den Rand oder an einen Kristall, rutscht er eine Reihe tiefer und kehrt um. Unten angekommen wandert er im unteren Bereich weiter, und von der Seite kommen einzelne Köpfe dazu.
* Kristalle halten drei Treffer aus und werden dabei kleiner.
* Eine **Fledermaus** flattert im Zickzack durch den unteren Bereich und frisst Kristalle.
* Punkte: Kopf 100, Glied 10, Kristall 1, Fledermaus 300, 600 oder 900, je näher sie an der Kanone ist.
* Berührt dich ein Glied oder die Fledermaus, ist ein Leben weg. Danach werden angeschlagene Kristalle repariert (je 5 Punkte), und der Rest des Wurms startet wieder oben. Alle 12.000 Punkte gibt es ein Leben dazu.
* Ist der ganze Wurm weg, steht „WAVE CLEARED“ auf dem Bildschirm. Der nächste Wurm ist länger, ab Welle 4 doppelt so schnell, und die Kristalle wechseln die Farbe.
* Nach dem letzten Leben steht „GAME OVER“. Ein neues Spiel lässt sich erst nach drei Sekunden starten.
* **Vorführung:** Kommt 15 Sekunden lang keine Eingabe (im laufenden Spiel 60 Sekunden), spielt der Computer selbst. Feuer startet ein eigenes Spiel, jede andere Eingabe führt zum Titelbild.
* **Schalter 10** auf dem Board: oben Ton an, unten stumm.

Und noch etwas: In diesem Spiel stecken ein paar Geheimnisse. Welche das sind und wie man sie findet, wird hier nicht verraten.

## Highscores auf SD-Karte

Die fünf besten Ergebnisse speichert das Spiel mit Namenskürzel auf einer SD-Karte, und zwar im großen Slot „SD-Card“ (siehe [zwei SD-Slots](?p=Suska_IV-B/anschluesse#zwei-sd-slots)).

* Die Karte muss mit FAT12, FAT16 oder FAT32 formatiert sein. exFAT geht nicht.
* Das Titelbild wechselt nach einigen Sekunden zur Bestenliste. Darunter steht, ob die Karte erkannt wurde, zum Beispiel „SD CARD OK“.
* Reichen die Punkte nach „GAME OVER“ für die Liste, wählst du drei Zeichen mit Driving Controller, Joystick, Maus oder Cursortasten und bestätigst jedes mit Feuer.
* Die Datei `LINDWURM.HIG` legt das Spiel beim ersten Eintrag selbst an. Am Computer lässt sie sich als Text öffnen. Zum Zurücksetzen einfach löschen.
* Ohne Karte gilt die Liste bis zum Ausschalten.

**Achtung:** Das Spiel schreibt auf jede FAT-formatierte Karte, die in diesem Slot steckt. Am besten nimmst du statt der Atari-Festplattenkarte eine eigene Karte oder schiebst den Schreibschutz vor.

## Download und Laden

Alles steckt in **[lindwurm-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/lindwurm-iv-b.zip)** aus dem aktuellen Release dieser Seite: fertige Konfiguration `LINDWURM_IV_B.sof`, VHDL-Quellen, Quartus-Projekt und Testbench. Den aktuellen Stand gibt es auch im GitHub-Repository unter [games/lindwurm-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/lindwurm-iv-b).

1. [lindwurm-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/lindwurm-iv-b.zip) herunterladen und entpacken.
2. Den USB-Blaster am JTAG-Stecker der Suska anschließen und in Quartus den Programmer öffnen (siehe [Flashen mit Quartus](?p=Dokumentation/quartus_flashen)).
3. Im Programmer den Modus **JTAG** wählen, `LINDWURM_IV_B.sof` hinzufügen und auf **Start** klicken.

Eine `.sof` landet nur im FPGA, nicht im Flash. Nach dem Aus- und Einschalten startet die Suska wieder ganz normal als Atari.

## Technik

Der Core ist komplett eigenständig und braucht nichts vom Suska-Core. Das Kristallfeld (40 × 30 Zellen) liegt im internen Speicher des FPGA, der Bildaufbau liest es immer einen Pixel im Voraus. Jedes Glied des Wurms folgt denselben Regeln wie ein Kopf, deshalb lenkt ein neuer Kristall mitten im Wurm den hinteren Teil ab. Die Maus kommt über den System-Controller (AVR) als Atari-IKBD-Mauspakete an. Der Core belegt etwa 14.400 Logikelemente, rund 18 % des FPGA.
