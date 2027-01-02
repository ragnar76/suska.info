# Can it run Doom?
2027-01-01 by ragnar
---
description: Doom läuft auf der Suska IV-B, auf einem eigenen RISC-V-Rechner im FPGA, mit Musik, Effekten und SD-Karte
author: ragnar
tags: [Atari, Suska, Suska IV-B, FPGA, VHDL, RISC-V, Doom, Spiele]
---
Nach sechs eigenen Spielen für die Suska IV-B kam irgendwann die Frage, die bei jeder Hardware irgendwann kommt: **Can it run Doom?** Die Antwort lautet: Ja!

<img src="assets/images/games-doom-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Freedoom auf der Suska IV-B: Titelbild" alt="Titelbild von Freedoom Phase 1: ein Kämpfer in grüner Rüstung mit Kettensäge vor rotem Hintergrund, daneben ein Monster mit blauen Hörnern.">

<img src="assets/images/games-doom-board.jpg" class="img-fluid mx-auto d-block mb-3" width="1130" height="900" loading="lazy" title="Doom auf der Suska IV-B" alt="Schreibtisch mit vielen Kabeln: vorne links die Suska IV-B, daneben USB-Blaster, Joystick und Tastatur, dahinter ein Monitor, auf dem Doom läuft.">

## Ein Rechner statt eines Spiels

Pong, Lindwurm und die anderen sind direkt in VHDL geschrieben. Bei Doom geht das nicht sinnvoll, dafür ist das Spiel viel zu groß. Zum Glück hat id Software den Quellcode vor vielen Jahren unter der GPL freigegeben. Man braucht also „nur“ einen Rechner, auf dem er läuft. Und den kann man in das FPGA hineinbauen.

Mit einem Atari hat dieser Rechner nichts zu tun. Er nutzt nur das Board: das FPGA, das SDRAM, den SD-Slot, HDMI, den Audio-DAC und die Eingabegeräte.

## In vier Schritten

1. **Speicher:** Zuerst kam ein Controller für die 64 MB SDRAM, zusammen mit einem Speichertest. Nach 26 Durchgängen ohne Fehler und rund 220 MB pro Sekunde war klar, dass es klappen kann.
2. **Prozessor:** Dann kam VexRiscv dazu, ein freier RISC-V-Core. Er läuft mit 64,5 MHz direkt aus dem SDRAM und hat zuerst nur Text auf den Bildschirm geschrieben.
3. **Bild und Eingabe:** Ein Ladeprogramm holt Doom und die Spieldaten von der SD-Karte. Das Bild hat die klassischen 320 × 200 Punkte mit 256 Farben. In diesem Schritt lief zum ersten Mal das Spiel, noch ganz ohne Ton.
4. **Ton:** Die Musik spielt ein FM-Synthesizer mit 18 Stimmen im FPGA. Das klingt wie auf einer frühen PC-Soundkarte. Dazu kommen bis zu acht Effekte gleichzeitig.

<img src="assets/images/games-doom-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Freedoom auf der Suska IV-B: Vorführung" alt="Blick durch einen Gang mit braunen Wänden und grauem Steinboden auf mehrere Gegner. Unten die Pistole und die Statusleiste mit Munition, Gesundheit und Gesicht.">

## Wie schnell ist es?

Beim ersten Versuch waren es je nach Szene zwischen 4 und 39 Bilder pro Sekunde. Vor allem draußen, mit viel Fläche und vielen Gegnern, wurde es zur Diashow. Geholfen haben größere Caches (je 16 KB für Befehle und Daten) und schnellere Zeichenroutinen. Danach waren es in der Anfangsdemo **14 bis 35 Bilder pro Sekunde**. Mit dem `*` im Ziffernblock lässt sich die Bildrate einblenden.

Erstaunlich wenig Platz braucht die Logik: Der ganze Rechner belegt nur etwa 7 % der Logik im FPGA, weniger als Himmelswacht. Dafür braucht er 59 % des internen Speichers, vor allem für Bild und Caches.

## Selbst ausprobieren

Die Anleitung mit Steuerung und Download steht auf der Seite **[Doom](?p=Games/doom)**. Kurz gesagt braucht es:

* eine SD-Karte mit FAT16 oder FAT32 im großen Slot
* `DOOM.BIN` und die `.sof` aus dem [aktuellen Release](https://github.com/ragnar76/suska.info/releases/tag/{RELEASE})
* eine Spieldatei

Die Spieldaten sind nicht dabei, denn freigegeben wurde nur der Quellcode. Wer ein eigenes Doom hat, kann dessen WAD-Datei nehmen. Alle anderen nehmen [Freedoom](https://freedoom.github.io/), das hat eigene Levels, Grafiken und Töne und ist frei. Auch die Bilder hier stammen daraus.

Geladen wird wie bei den anderen Spielen per JTAG. Nach dem Aus- und Einschalten ist die Suska wieder ein ganz normaler Atari.

## Nachtrag vom 2. Januar 2027

Hier stand zuerst, was noch fehlt: Spielstände, die das Ausschalten überleben, und etwas mehr Tempo. Beides gibt es jetzt.

* **Tempo:** Ein eigenes Zeichenwerk im FPGA malt Wände, Böden und Figuren, und der Prozessor läuft mit 86 statt 64,5 MHz. Auf dem Board gemessen sind es in den ersten beiden Levels des originalen Doom im Mittel **knapp 60 Bilder pro Sekunde**, im ersten Level von Freedoom **53**. Der Platzbedarf steigt auf rund 12 % der Logik und 78 % des internen Speichers.
* **Spielstände** liegen als Dateien auf der SD-Karte.
* **Mehr Spiele und Level:** Doom II, Final Doom und Zusatz-WADs wie die Master Levels laufen auch, SIGIL sogar als fünfte Episode.
* **Steuerung:** W, A, S, D und die Maus, dazu Neustart mit Strg + Alt + Entf.

Die Einzelheiten stehen auf der Seite [Doom](?p=Games/doom).

## Danke

An id Software für den freigegebenen Quellcode und an alle, die an [doomgeneric](https://github.com/ozkl/doomgeneric), VexRiscv und Freedoom arbeiten.
