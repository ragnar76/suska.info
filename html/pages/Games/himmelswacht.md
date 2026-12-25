Himmelswacht
---
description: Himmelswacht, ein Raketenabwehr-Spiel als eigener FPGA-Core für die Suska-IV-B, mit Maus, Tastatur, Joystick oder Atari Driving Controller
status: 200
order: 30
siehe: Games/pong, Games/ziegelei, Games/grenzflug, Games/lindwurm, Games/spinnennetz, Dokumentation/quartus_flashen
hinweis: Ein Hobbyprojekt, getestet auf einer Suska-IV-BH (HDMI). Der Core ersetzt den Atari nur bis zum nächsten Ausschalten, am Flash ändert sich nichts.
---
**Himmelswacht** ist ein Raketenabwehr-Spiel als eigener FPGA-Core für die **Suska-IV-B**. Von oben fallen Raketen auf sechs Städte und drei Abschussrampen. Du zielst mit dem Fadenkreuz und schickst Abfangraketen hinauf, deren Explosionen die angreifenden Raketen erwischen.

<img src="assets/images/games-himmelswacht-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Himmelswacht: Titelbild" alt="Nachthimmel mit Farbverlauf und Sternen, unten grüner Boden mit sechs Städten und drei Abschussrampen. In der Mitte steht groß HIMMELSWACHT, darunter PRESS BUTTON TO PLAY und (c) by suska.info.">

<img src="assets/images/games-himmelswacht-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Himmelswacht: Vorführung" alt="Himmelswacht während der Vorführung: Rote Raketenspuren ziehen schräg vom oberen Rand nach unten, hellblaue Abfangraketen steigen von den Rampen auf, dazwischen bunte runde Explosionen. Oben links die Punkte, in der Mitte die Welle.">

## Steuerung

| Eingabe | Wirkung |
|---|---|
| Maus | Fadenkreuz, linke Taste feuert |
| Tastatur | Cursortasten, Leertaste feuert |
| Joystick (Joystick 1) | Fadenkreuz, Feuer |
| Atari Driving Controller CX20 (Joystick 1) | Drehen bewegt das Fadenkreuz waagerecht, Knopf feuert |

Weil die Maus eingeschaltet ist, meldet der System-Controller Joystick 0 nicht. Joystick und Driving Controller gehören deshalb an Joystick 1.

## Spielablauf

* Nach dem Laden erscheint das Titelbild. Feuer startet ein Spiel.
* Feuer schickt eine Abfangrakete von der nächsten Rampe, die noch Munition hat, zum Fadenkreuz. Dort explodiert sie.
* Jede Rakete, die in eine Explosion fliegt, ist abgefangen und explodiert selbst. So entstehen Kettenreaktionen.
* Jede Rampe hat 10 Abfangraketen, die Striche unter der Rampe zeigen den Vorrat. Ein Treffer auf eine Rampe vernichtet ihre restliche Munition, ein Treffer auf eine Stadt die Stadt.
* Punkte: 25 pro abgefangener Rakete. Nach jeder Welle gibt es 5 Punkte pro übrige Abfangrakete und 100 pro Stadt, danach werden die Rampen aufgefüllt. Jede Welle bringt mehr und schnellere Raketen.
* Sind alle Städte zerstört, steht „GAME OVER“. Ein neues Spiel lässt sich erst nach drei Sekunden starten.
* **Vorführung:** Kommt 15 Sekunden lang keine Eingabe (im laufenden Spiel 60 Sekunden), spielt der Computer selbst. Feuer startet ein eigenes Spiel, jede andere Eingabe führt zum Titelbild.
* **Schalter 10** auf dem Board: oben Ton an, unten stumm.

Und noch etwas: In diesem Spiel stecken ein paar Geheimnisse. Welche das sind und wie man sie findet, wird hier nicht verraten.

## Highscores auf SD-Karte

Die fünf besten Ergebnisse speichert das Spiel mit Namenskürzel auf einer SD-Karte, und zwar im großen Slot „SD-Card“ (siehe [zwei SD-Slots](?p=Suska_IV-B/anschluesse#zwei-sd-slots)).

* Die Karte muss mit FAT12, FAT16 oder FAT32 formatiert sein. exFAT geht nicht.
* Das Titelbild wechselt nach einigen Sekunden zur Bestenliste. Darunter steht, ob die Karte erkannt wurde, zum Beispiel „SD CARD OK“.
* Reichen die Punkte nach „GAME OVER“ für die Liste, wählst du drei Zeichen mit Driving Controller, Joystick, Maus oder Cursortasten und bestätigst jedes mit Feuer.
* Die Datei `HIMMELSW.HIG` legt das Spiel beim ersten Eintrag selbst an. Am Computer lässt sie sich als Text öffnen. Zum Zurücksetzen einfach löschen.
* Ohne Karte gilt die Liste bis zum Ausschalten.

**Achtung:** Das Spiel schreibt auf jede FAT-formatierte Karte, die in diesem Slot steckt. Am besten nimmst du statt der Atari-Festplattenkarte eine eigene Karte oder schiebst den Schreibschutz vor.

## Download und Laden

Alles steckt in **[himmelswacht-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/himmelswacht-iv-b.zip)** aus dem aktuellen Release dieser Seite: fertige Konfiguration `HIMMELSWACHT_IV_B.sof`, VHDL-Quellen, Quartus-Projekt und Testbench. Den aktuellen Stand gibt es auch im GitHub-Repository unter [games/himmelswacht-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/himmelswacht-iv-b).

1. [himmelswacht-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/himmelswacht-iv-b.zip) herunterladen und entpacken.
2. Den USB-Blaster am JTAG-Stecker der Suska anschließen und in Quartus den Programmer öffnen (siehe [Flashen mit Quartus](?p=Dokumentation/quartus_flashen)).
3. Im Programmer den Modus **JTAG** wählen, `HIMMELSWACHT_IV_B.sof` hinzufügen und auf **Start** klicken.

Eine `.sof` landet nur im FPGA, nicht im Flash. Nach dem Aus- und Einschalten startet die Suska wieder ganz normal als Atari.

## Technik

Der Core ist komplett eigenständig und braucht nichts vom Suska-Core. Es gibt keinen Bildspeicher: Während eine Bildzeile ausgegeben wird, rechnet der Core für die nächste Zeile aus, wo jede Raketenspur und jede Explosion sie schneidet. Beim Ausgeben werden dann nur noch diese Abschnitte verglichen. Die Spielrechnung läuft nach jedem Bild als Ablauf in mehreren Schritten, die Steigungen der Flugbahnen berechnet ein serieller Dividierer. Der Core belegt etwa 14.200 Logikelemente, rund 17 % des FPGA.
