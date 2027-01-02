# Spiele für die Suska IV-B!
2026-12-12 by ragnar
---
description: Pong, Ziegelei, Himmelswacht und seit dem Edit auch Grenzflug, Lindwurm und Spinnennetz: eigene FPGA-Cores machen die Suska IV-B zur Spielkonsole
author: ragnar
tags: [Atari, Suska, Suska IV-B, FPGA, VHDL, Spiele]
---
Eigentlich wollte ich nur wissen, ob ich überhaupt einen eigenen Core auf die Suska IV-B bekomme. Am Anfang stand ein Testbild mit Farbbalken. Ein paar Abende später sind daraus **drei Spiele** geworden, die es jetzt unter dem neuen Menüpunkt *Games* gibt.

<img src="assets/images/games-ziegelei-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Ziegelei: Titelbild" alt="Oben eine bunte Mauer aus sechs Reihen Steinen, unten der Schläger mit dem Ball. In der Mitte steht groß ZIEGELEI, darunter PRESS BUTTON TO PLAY.">

## Die Spiele

* **[Pong](?p=Games/pong):** Der Klassiker, gegen den Computer. Der spielt absichtlich nicht perfekt, sonst macht es keinen Spaß.
* **[Ziegelei](?p=Games/ziegelei):** Ein Mauerbrecher mit 6 × 12 Steinen und drei Bällen. Mit dem Atari Driving Controller spielt es sich am besten.
* **[Himmelswacht](?p=Games/himmelswacht):** Raketen fallen auf sechs Städte, und man fängt sie mit Abfangraketen ab. Mit Kettenreaktionen, Wellen und Punkten für jede gerettete Stadt.

Alle drei haben ein Titelbild, eine Vorführung, wenn eine Weile niemand spielt, und am Ende ein ordentliches „GAME OVER“. Gesteuert wird mit Tastatur, Joystick oder dem Driving Controller, bei Himmelswacht auch mit der Maus. Ton gibt es über den Audio-DAC des Boards, Schalter 10 macht ihn aus.

## Wie kommt das Spiel auf die Suska?

Die Spiele werden als `.sof` per JTAG geladen, mit einem USB-Blaster und dem Quartus-Programmer. Damit landen sie nur im FPGA und nicht im Flash. Nach dem Aus- und Einschalten ist die Suska wieder ein ganz normaler Atari. Kaputt machen kann man also nichts.

Für jedes Spiel gibt es im [aktuellen Release](https://github.com/ragnar76/suska.info/releases/tag/{RELEASE}) eine Zip-Datei mit der fertigen `.sof`, den VHDL-Quellen, dem Quartus-Projekt und den Testbenches. Die Links stehen auch auf den Spielseiten.

## Was ich dabei gelernt habe

Die Cores sind komplett eigenständig und brauchen nichts vom Suska-Core. Ein paar Dinge waren trotzdem spannend:

* **Quartus:** Für den Cyclone 10 LP der IV-B braucht man Quartus Prime Lite 24.1. Das alte Quartus 13.1 kennt den Chip nicht.
* **Eingaben:** Tastatur, Joystick und Maus kommen über den System-Controller (AVR) im Atari-IKBD-Protokoll. Der AVR spricht auch mit einem fremden Core, man muss ihm nur die richtigen Kommandos schicken.
* **Kein Bildspeicher:** Alle drei Spiele berechnen jeden Pixel genau in dem Moment, in dem er auf den Bildschirm geht. Bei Himmelswacht mit seinen schrägen Raketenspuren war das die größte Knobelei.
* **Platz:** Selbst Himmelswacht belegt nur rund 10 % des FPGA. Da passt noch einiges rein.

## Kleingedrucktes

Wer die Spiele ausprobiert: Ich freue mich über Rückmeldungen.

## Edit, 13.12.2026: Drei neue Spiele

Es hat mich nicht losgelassen. Aus drei Spielen sind inzwischen **sechs** geworden:

* **[Grenzflug](?p=Games/grenzflug):** Ein seitlich scrollendes Ballerspiel. Mit einem Gleiter beschützt du die Siedler in einem endlosen Tal vor Greifern, die sie nach oben tragen. Schafft es ein Greifer bis oben, wird aus ihm ein Jäger, der direkt auf dich zufliegt. Oben zeigt ein Radar das ganze Tal.
* **[Lindwurm](?p=Games/lindwurm):** Ein Wurm aus vielen Gliedern windet sich durch eine Höhle voller Kristalle nach unten. Jedes getroffene Glied wird zum Kristall, und der Wurm zerfällt in zwei Teile. Am besten spielt es sich mit der Maus.
* **[Spinnennetz](?p=Games/spinnennetz):** Du sitzt als Spinne am Rand deines Netzes, und aus der Mitte krabbeln Insekten die Fäden herauf. Gemacht ist es für den Atari Driving Controller: Eine Raste ist genau ein Faden weiter.

<img src="assets/images/games-neue-spiele.png" class="img-fluid mx-auto d-block mb-3" width="1296" height="976" loading="lazy" title="Lindwurm und Grenzflug" alt="Vier Bildschirmfotos. Oben Lindwurm: links das Titelbild mit türkisen Kristallen auf dunklem Grund, rechts das Spiel mit einem grünen Wurm oben rechts, Kristallen und der Kanone unten. Unten Grenzflug: links das Titelbild über violetten Bergen, rechts ein weißer Gleiter, der auf grüne Greifer schießt, darüber die Radarleiste.">

<img src="assets/images/games-spinnennetz-uebersicht.png" class="img-fluid mx-auto d-block mb-3" width="1296" height="488" loading="lazy" title="Spinnennetz" alt="Zwei Bildschirmfotos von Spinnennetz: links das Titelbild mit einem blauen, runden Netz aus Fäden, rechts ein rotes, dreieckiges Netz, auf dessen Fäden hellblaue Insekten nach außen krabbeln, am linken Rand die gelbe Spinne beim Schuss.">

Bei Lindwurm liegt das Kristallfeld im internen Speicher des FPGA, die ersten drei Spiele kamen noch ganz ohne Speicher aus. Auch diese drei gibt es als Zip im [aktuellen Release](https://github.com/ragnar76/suska.info/releases/tag/{RELEASE}).
