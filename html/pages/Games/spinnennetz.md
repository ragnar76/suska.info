Spinnennetz
---
description: Spinnennetz, ein Schießspiel als eigener FPGA-Core für die Suska-IV-B, gemacht für den Atari Driving Controller, auch mit Maus, Tastatur oder Joystick
status: 200
order: 60
siehe: Games/lindwurm, Games/grenzflug, Games/himmelswacht, Dokumentation/quartus_flashen
hinweis: Ein Hobbyprojekt, getestet auf einer Suska-IV-BH (HDMI). Der Core ersetzt den Atari nur bis zum nächsten Ausschalten, am Flash ändert sich nichts.
---
**Spinnennetz** ist ein Schießspiel als eigener FPGA-Core für die **Suska-IV-B**. Du bist eine Spinne am Rand deines Netzes und blickst hinein bis zur Mitte. Von dort krabbeln Insekten die Fäden herauf, und du schießt den Faden hinunter, an dem du sitzt. Gemacht ist es für den Atari Driving Controller: Eine Raste ist genau ein Faden weiter.

<img src="assets/images/games-spinnennetz-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Spinnennetz: Titelbild" alt="Ein rundes blaues Netz aus Linien, von vorn gesehen, mit kleinem Kreis in der Mitte. Darüber steht groß SPINNENNETZ, darunter PRESS BUTTON TO PLAY und (c) by suska.info.">

<img src="assets/images/games-spinnennetz-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Spinnennetz: Vorführung" alt="Spinnennetz während der Vorführung in Welle 5: ein rotes dreieckiges Netz mit kleinem Dreieck in der Mitte. Links am Rand sitzt die gelbe Spinne und schießt gelbe Schüsse den Faden hinunter, auf anderen Fäden krabbeln türkise Insekten herauf. Oben stehen Punkte, Welle und Leben.">

## Steuerung

| Eingabe | Wirkung |
|---|---|
| Driving Controller (an X6) | eine Raste = ein Faden, links drehen = gegen den Uhrzeigersinn, Knopf feuert |
| Maus | waagerecht bewegen wechselt den Faden, linke Taste feuert, rechte Taste Netzbeben |
| Tastatur | Cursor links/rechts (oder A/D), Leertaste feuert, B, Return oder Cursor runter: Netzbeben |
| Joystick an X6 | links/rechts, Feuer, runter = Netzbeben |

Hält man Feuer gedrückt, schießt die Spinne laufend. Weil die Maus eingeschaltet ist, meldet der Atari Joystick 0 nicht, Joystick und Driving Controller gehören deshalb an X6. Schalter 10 schaltet den Ton.

## Spielablauf

- **Käfer** kriechen geradeaus herauf und spucken ab und zu eine Giftblase zum Rand. **Hüpfer** springen unterwegs in Nachbarfäden.
- Wer den Rand erreicht, kauert dort **gepanzert**, Schüsse prallen ab. Dann springt er Faden für Faden auf die Spinne zu. Mitten im Sprung ist er ungeschützt: Ein Schuss in dem Faden, aus dem er kommt oder in den er springt, erwischt ihn. Stehen bleiben und feuern ist also oft die beste Abwehr.
- Landet er im Faden der Spinne, oder läuft die Spinne in einen kauernden Gegner, ist sofort ein Leben weg. Läuft schon ein Gegner am Rand, kommt ein neuer aus der Gegenrichtung.
- Das **Netzbeben** gibt es zweimal pro Welle. Das erste räumt das ganze Netz ab, auch die gepanzerten Gegner. Das zweite erledigt nur noch einen Gegner, bevorzugt einen am Rand.
- Eine Welle ist geschafft, sobald nichts mehr nachkommt und kein Gegner mehr im Netz ist. Die am Rand verschwinden dann einfach.
- Nach einem verlorenen Leben fallen alle gepanzerten Gegner zurück in die Mitte und verlieren ihren Panzer.
- Jede Welle hat eine neue Netzform und neue Farben: Kreis, Quadrat, Stern, Dreieck, Blume und offene Formen wie eine Rinne, bei denen es am Ende nicht weitergeht. Mit jeder Welle kommen mehr und schnellere Gegner.
- 3 Leben, alle 10.000 Punkte ein weiteres.
- Spielt eine Weile niemand, führt der Computer das Spiel vor. Feuer startet ein eigenes Spiel.

Und noch etwas: In diesem Spiel stecken ein paar Geheimnisse. Welche das sind und wie man sie findet, wird hier nicht verraten.

## Highscores auf SD-Karte

Die fünf besten Ergebnisse speichert das Spiel mit Namenskürzel auf einer SD-Karte, und zwar im großen Slot „SD-Card“ (siehe [zwei SD-Slots](?p=Suska_IV-B/anschluesse#zwei-sd-slots)).

* Die Karte muss mit FAT12, FAT16 oder FAT32 formatiert sein. exFAT geht nicht.
* Das Titelbild wechselt nach einigen Sekunden zur Bestenliste. Darunter steht, ob die Karte erkannt wurde, zum Beispiel „SD CARD OK“.
* Reichen die Punkte nach „GAME OVER“ für die Liste, wählst du drei Zeichen mit Driving Controller, Joystick, Maus oder Cursortasten und bestätigst jedes mit Feuer.
* Die Datei `SPINNENN.HIG` legt das Spiel beim ersten Eintrag selbst an. Am Computer lässt sie sich als Text öffnen. Zum Zurücksetzen einfach löschen.
* Ohne Karte gilt die Liste bis zum Ausschalten.

**Achtung:** Das Spiel schreibt auf jede FAT-formatierte Karte, die in diesem Slot steckt. Am besten nimmst du statt der Atari-Festplattenkarte eine eigene Karte oder schiebst den Schreibschutz vor.

## Download und Laden

Alles steckt in **[spinnennetz-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/spinnennetz-iv-b.zip)** aus dem aktuellen Release dieser Seite: fertige Konfiguration `SPINNENNETZ_IV_B.sof`, VHDL-Quellen, Quartus-Projekt und Testbench. Den aktuellen Stand gibt es auch im GitHub-Repository unter [games/spinnennetz-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/spinnennetz-iv-b).

1. [spinnennetz-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/spinnennetz-iv-b.zip) herunterladen und entpacken.
2. Den USB-Blaster am JTAG-Stecker der Suska anschließen und in Quartus den Programmer öffnen (siehe [Flashen mit Quartus](?p=Dokumentation/quartus_flashen)).
3. Im Programmer den Modus **JTAG** wählen, `SPINNENNETZ_IV_B.sof` hinzufügen und auf **Start** klicken.

Eine `.sof` landet nur im FPGA, nicht im Flash. Nach dem Aus- und Einschalten startet die Suska wieder ganz normal als Atari.

## Technik

Der Core ist komplett eigenständig und braucht nichts vom Suska-Core. Anders als die anderen Spiele hat Spinnennetz einen echten Bildspeicher im FPGA, und zwar zweimal: Während ein Bild angezeigt wird, zeichnet ein Linienzeichner das nächste in den anderen Speicher. So entsteht der Vektor-Look aus lauter Linien. Ein Bild ist nach rund 26.000 Takten fertig, Zeit wäre für 420.000. Der Core belegt etwa 13.700 Logikelemente, rund 17 % des FPGA, aber fast die Hälfte des internen Speichers.
