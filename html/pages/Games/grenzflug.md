Grenzflug
---
description: Grenzflug, ein seitlich scrollendes Ballerspiel als eigener FPGA-Core für die Suska-IV-B, mit Tastatur, Joystick oder Atari Driving Controller
status: 200
order: 40
siehe: Games/lindwurm, Games/spinnennetz, Games/himmelswacht, Dokumentation/quartus_flashen
hinweis: Ein Hobbyprojekt, getestet auf einer Suska-IV-BH (HDMI). Der Core ersetzt den Atari nur bis zum nächsten Ausschalten, am Flash ändert sich nichts.
---
**Grenzflug** ist ein seitlich scrollendes Ballerspiel als eigener FPGA-Core für die **Suska-IV-B**. Ein Gleiter verteidigt die Siedler in einem Tal, das sich endlos wiederholt. Grüne **Greifer** holen sich Siedler und tragen sie nach oben. Kommt ein Greifer oben an, ist der Siedler verloren, und aus dem Greifer wird ein roter **Jäger**, der direkt auf dich zufliegt.

<img src="assets/images/games-grenzflug-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Grenzflug: Titelbild" alt="Violetter Abendhimmel mit Sternen über einer violetten Bergkette, am Boden zwei gelbe Siedler. Oben eine Leiste mit Punkten, einem Scanner und den übrigen Leben. In der Mitte steht groß GRENZFLUG, darunter PRESS BUTTON TO PLAY und (c) by suska.info.">

<img src="assets/images/games-grenzflug-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Grenzflug: Vorführung" alt="Grenzflug während der Vorführung: Ein weißer Gleiter schießt hellblaue Strahlen nach links auf zwei grüne Greifer, unten die Berge mit zwei Siedlern. Im Scanner oben sind alle Gegner und Siedler des Tals als Punkte zu sehen.">

## Steuerung

| Eingabe | Wirkung |
|---|---|
| Tastatur | Cursortasten oder W/A/S/D fliegen, Leertaste schießt, B oder Return zündet eine Druckwelle |
| Joystick (Joystick 0 oder 1) | fliegen, Feuer schießt |
| Atari Driving Controller CX20 (Joystick 1) | Drehen bewegt den Gleiter hoch und runter, Knopf schießt; links und rechts dann über die Tastatur |

Der Atari-Joystick hat nur einen Knopf, die Druckwelle gibt es deshalb nur auf der Tastatur.

## Spielablauf

* Nach dem Laden erscheint das Titelbild. Leertaste oder Feuer startet ein Spiel.
* Links und rechts geben Schub, der Gleiter hat Trägheit. Beim Umdrehen schiebt die Kamera ihn auf die andere Bildseite, damit nach vorn mehr zu sehen ist.
* Oben in der Mitte zeigt ein **Scanner** das ganze Tal mit allen Gegnern und Siedlern, der Rahmen markiert den sichtbaren Ausschnitt.
* Wird ein Greifer mit seiner Last abgeschossen, fällt der Siedler: Aus geringer Höhe landet er sicher, sonst musst du ihn im Flug auffangen und am Boden absetzen.
* Die **Druckwelle** zerstört alle Gegner im Bild. Drei gibt es pro Spiel.
* Punkte: 150 pro Gegner, 250 pro geretteten Siedler. Nach jeder Welle gibt es einen Bonus für jeden übrigen Siedler, alle 10.000 Punkte ein Extraleben.
* Sind alle Siedler verloren, gibt es nur noch Jäger. Alle fünf Wellen kommen die Siedler zurück.
* Nach einem Treffer steht kurz „GET READY“, nach einer Welle „WAVE CLEARED“, nach dem letzten Leben „GAME OVER“. Ein neues Spiel lässt sich dann erst nach drei Sekunden starten.
* **Vorführung:** Kommt 15 Sekunden lang keine Eingabe (im laufenden Spiel 60 Sekunden), spielt der Computer selbst. Feuer startet ein eigenes Spiel, jede andere Eingabe führt zum Titelbild.
* **Schalter 10** auf dem Board: oben Ton an, unten stumm.

Und noch etwas: In diesem Spiel stecken ein paar Geheimnisse. Welche das sind und wie man sie findet, wird hier nicht verraten.

## Highscores auf SD-Karte

Die fünf besten Ergebnisse speichert das Spiel mit Namenskürzel auf einer SD-Karte, und zwar im großen Slot „SD-Card“ (siehe [zwei SD-Slots](?p=Suska_IV-B/anschluesse#zwei-sd-slots)).

* Die Karte muss mit FAT12, FAT16 oder FAT32 formatiert sein. exFAT geht nicht.
* Das Titelbild wechselt nach einigen Sekunden zur Bestenliste. Darunter steht, ob die Karte erkannt wurde, zum Beispiel „SD CARD OK“.
* Reichen die Punkte nach „GAME OVER“ für die Liste, wählst du drei Zeichen mit Driving Controller, Joystick oder Cursortasten und bestätigst jedes mit Feuer.
* Die Datei `GRENZFLU.HIG` legt das Spiel beim ersten Eintrag selbst an. Am Computer lässt sie sich als Text öffnen. Zum Zurücksetzen einfach löschen.
* Ohne Karte gilt die Liste bis zum Ausschalten.

**Achtung:** Das Spiel schreibt auf jede FAT-formatierte Karte, die in diesem Slot steckt. Am besten nimmst du statt der Atari-Festplattenkarte eine eigene Karte oder schiebst den Schreibschutz vor.

## Download und Laden

Alles steckt in **[grenzflug-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/grenzflug-iv-b.zip)** aus dem aktuellen Release dieser Seite: fertige Konfiguration `GRENZFLUG_IV_B.sof`, VHDL-Quellen, Quartus-Projekt und Testbench. Den aktuellen Stand gibt es auch im GitHub-Repository unter [games/grenzflug-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/grenzflug-iv-b).

1. [grenzflug-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/grenzflug-iv-b.zip) herunterladen und entpacken.
2. Den USB-Blaster am JTAG-Stecker der Suska anschließen und in Quartus den Programmer öffnen (siehe [Flashen mit Quartus](?p=Dokumentation/quartus_flashen)).
3. Im Programmer den Modus **JTAG** wählen, `GRENZFLUG_IV_B.sof` hinzufügen und auf **Start** klicken.

Eine `.sof` landet nur im FPGA, nicht im Flash. Nach dem Aus- und Einschalten startet die Suska wieder ganz normal als Atari.

## Technik

Der Core ist komplett eigenständig und braucht nichts vom Suska-Core. Es gibt keinen Bildspeicher: Während eine Bildzeile ausgegeben wird, holt der Core für die nächste Zeile die passenden Zeilen aus den Bitmaps aller sichtbaren Objekte. Die Berge werden aus 64 Stützpunkten interpoliert, die Sterne ziehen langsamer vorbei als die Landschaft. Die Spielrechnung läuft nach jedem Bild als Ablauf in mehreren Schritten. Der Core belegt etwa 15.100 Logikelemente, rund 19 % des FPGA.
