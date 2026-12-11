Suska III-T
---
description: Das Suska-III-T (Tiny): angekündigt, aber nie erhältlich
status: 200
order: 10
hinweis: Das III-T ist nie erschienen. Diese Seite sammelt, was darüber bekannt ist. Wer mehr weiß oder Fotos hat, gerne melden!
---
Das **Suska-III-T** (T = *Tiny*) sollte das kleine Gegenstück zum III-C werden. Wolfgang hat es auf [experiment-s.de](https://www.experiment-s.de/de/boards/suska-iii-t/) als „in Vorbereitung“ angekündigt, erhältlich war es aber nie. Dort ist auch ein Foto des Prototyps zu sehen.

## Die Idee

Das III-C bildet fast alle Schnittstellen eines originalen ST nach. Das III-T sollte einen anderen Weg gehen: Statt der alten Atari-Anschlüsse hatte es **fünf USB-Anschlüsse** und eine **Ethernet-Schnittstelle**. Damit hätte man im Prinzip alle modernen Peripheriegeräte anschließen können.

## Geplante Ausstattung

| | |
|---|---|
| Arbeitsspeicher | 128 MB DDR |
| Flash | 32 MB |
| USB | 5 Anschlüsse |
| Netzwerk | Ethernet |
| Speicherkarten | 2 Micro-SD-Slots |
| Sound | Soundsystem mit Audio-Codec |
| Sonstiges | Uhr, Radio-Chip, Anschluss für ein LCD-Panel, touchfähig |
| Erweiterung | Steckverbinder für ein Erweiterungs-FPGA-Board |

## Spuren in der Configware

In der älteren Core-Sammlung **2K20A** gibt es zwei Quartus-Projekte für das Board: `Suska-III-T-Core-F` und `Suska-III-T2-Core-F`. Als FPGA ist dort ein **Cyclone III EP3C40** eingetragen, also ein etwas größerer Chip als der EP3C25 des III-B. Ob es zwei Board-Versionen gab oder nur zwei Core-Varianten, ist nicht bekannt.

## Quellen

* [Suska-III-T auf experiment-s.de](https://www.experiment-s.de/de/boards/suska-iii-t/) (Stand Dezember 2026)
* Configware 2K20A von experiment-s.de: `backend/Altera/Suska-III-T-Core-F/Suska-III-T-Core-F.qsf`
