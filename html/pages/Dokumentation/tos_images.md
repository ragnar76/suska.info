TOS-Images erstellen
---
description: Woher man TOS- und EmuTOS-Images bekommt, wie man sie auf 512 KB auffüllt und zu einer TOS-Kollektion zusammenbaut
status: 200
order: 35
os: linux
siehe: Suska_III-B/flashen, Suska_III-C/flashen, Suska_IV-B/flashen, Dokumentation/allgemeine_tipps
---
Jede Suska hat einen eigenen Flash-Chip für das Betriebssystem, aufgeteilt in **Slots zu je 512 KB**. Welcher Slot bootet, wählt man mit den Config-Schaltern. Diese Seite zeigt, wie man die Images dafür vorbereitet. Das Flashen selbst steht auf den Seiten der Boards.

| Board | TOS-Flash | So wird geflasht |
|---|---|---|
| III-C | 4 MB, 8 Slots | jedes Image einzeln in seinen Slot, siehe [III-C flashen](?p=Suska_III-C/flashen#5-tos-flashen) |
| III-B | 8 MB, 16 Slots | immer die ganze Kollektion, siehe [III-B flashen](?p=Suska_III-B/flashen#4-tos-flashen) |
| IV-B | 8 MB, 16 Slots | ganze Kollektion oder einzelner Slot, siehe [IV-B flashen](?p=Suska_IV-B/flashen#4-tos-flashen) |

Die Images werden so verwendet, wie sie sind. Ein Byte-Tausch wie bei manchen Emulatoren oder EPROM-Brennern ist nicht nötig.

## 1. Images besorgen

* **EmuTOS:** frei und kostenlos. Von [emutos.sourceforge.io](https://emutos.sourceforge.io/) die **512-KB-Variante** (`emutos-512k-…zip`) herunterladen. Sie ist schon genau 512 KB groß.
* **EmuTOS für die IV-B:** Hier besser die angepasste Fassung `etoscurr.img` nehmen, siehe [EmuTOS für die IV-B](#emutos-fuer-die-iv-b) weiter unten.
* **Original-TOS:** Das Atari-TOS ist weiterhin urheberrechtlich geschützt. Man liest es am besten aus dem eigenen Atari aus.
* **Fertige Kollektionen:** Auf der Daten-CD des III-B und im suska4-Repository liegen fertige Kollektionen, z. B. `r-b4dbg.img` für die IV-B.
* **TOS 4.04 für die IV-B** muss vorher gepatcht werden, mit [TOSPATCH von Markus Heiden](https://www.markusheiden.de/atari/tospatch.html). TOSPATCH und die passende Patch-Datei `404_BF.FIL` liegen auf der SD-Karte der IV-B, siehe [IV-B Tipps](?p=Suska_IV-B/tipps).

### EmuTOS für die IV-B

Auf dem III-B und dem III-C läuft das normale EmuTOS von der EmuTOS-Webseite. Auf der IV-B läuft es auch, aber **langsam**: Die IV-B hat 48 MB ALTRAM, und dann schaltet das normale EmuTOS den Blitter ab, weil ein originaler Blitter nur 24-Bit-Adressen kann. Der Blitter der Suska kann 32 Bit. Für die IV-B gibt es deshalb ein angepasstes EmuTOS.

**Fertig gebaut** liegt es im Ordner [`Tos/` von umatthe/suska4](https://github.com/umatthe/suska4/tree/main/Tos), jeweils genau 512 KB:

| Datei | Wofür |
|---|---|
| `etoscurr.img` | das normale EmuTOS für die IV-B, mit Blitter und ALTRAM. **Das ist die richtige Wahl.** |
| `etosdebug.img` | wie `etoscurr`, gibt zusätzlich Meldungen über die serielle Schnittstelle (MFP, 38400 Bd, 8N1) aus |
| `etoscli.img` | EmuTOS mit Kommandozeile, auf HDMI und seriell (MFP, 38400 Bd, 8N1) |
| `testtos.img` | `etoscurr` mit Anpassungen für 800 × 480 Bildpunkte, zum Ausprobieren mit `TESTTOS.PRG` |

Wer zum Beispiel 16 Slots mit demselben EmuTOS füllen will, nimmt also `etoscurr.img`.

**Selbst bauen** muss man nur, wenn man eine neuere Fassung möchte. Die Quellen mit dem Blitter-Patch liegen im Branch `suska` von [umatthe/emutos-suska](https://github.com/umatthe/emutos-suska/tree/suska). Dort gibt es für jede Variante eine fertige Vorlage `localconf.h.*`. Gebaut wird mit einem 68k-Crosscompiler, wie in der EmuTOS-Anleitung (`doc/` im Repository) beschrieben:

```
git clone -b suska https://github.com/umatthe/emutos-suska.git
cd emutos-suska
ln -sf localconf.h.cur localconf.h
make 512 UNIQUE=de
```

Heraus kommt `etos512de.img`, genau 512 KB groß. Das entspricht `etoscurr.img`. Mit `localconf.h.dbg` entsteht die Debug-Fassung, mit `localconf.h.cli` die Fassung mit Kommandozeile, mit `localconf.h.etos` ein EmuTOS ohne die Suska-Anpassungen. Statt `make 512` baut `make prg` ein `emutos.prg`, das man vom Desktop aus starten und so ohne Flashen ausprobieren kann. Das Skript `makeall` im Repository baut alle Varianten auf einmal.

Wer eine eigene `localconf.h` schreibt, braucht mindestens diese Zeilen:

```
#define SUSKA 1
#define UMA 1
#define CONF_WITH_SCSI 0
#define CONF_WITH_SCSI_DRIVER 1
```

## 2. Auf 512 KB auffüllen

Jedes Image muss genau einen Slot füllen, also **512 KB = 524288 Byte** groß sein. Kleinere Images füllt man hinten mit Nullen auf:

| Image | Größe | Auffüllen |
|---|---|---|
| TOS 1.x | 192 KB | 320 KB Nullen anhängen |
| TOS 2.x, 3.x | 256 KB | 256 KB Nullen anhängen |
| TOS 4.x | 512 KB | passt so |
| EmuTOS 512k | 512 KB | passt so |

Unter Linux geht das mit `truncate`. Es hängt Nullen an, bis die angegebene Größe erreicht ist:

```
cp tos104de.img tos104de-512k.img
truncate -s 512K tos104de-512k.img
```

Für leere Slots braucht man eine Leerdatei mit 512 KB:

```
truncate -s 512K leer512k.img
```

Prüfen, ob alles stimmt:

```
ls -l *.img
```

Jede Datei muss `524288` Byte groß sein.

## 3. Kollektion zusammenbauen (III-B und IV-B)

Eine Kollektion ist eine einzige Datei mit **16 Images hintereinander**, zusammen genau 8 MB. Das erste Image landet in Slot 0, das letzte in Slot 15. Fehlende Slots füllt man mit `leer512k.img`.

```
cat leer512k.img leer512k.img tos162de.img tos162uk.img tos206de.img tos206uk.img \
    tos306bf.img tos404bf.img etos140.img tos404bf-68k30l.img leer512k.img \
    leer512k.img leer512k.img etoscurr.img etosdebug.img etoscli.img > meine-kollektion.img
```

Das ist die Belegung der Standard-Kollektion `r-b4.img` der IV-B. Die Größe muss danach genau **8388608 Byte** sein:

```
ls -l meine-kollektion.img
```

Welche Schalterstellung welchen Slot wählt, steht bei den Boards. Die Schalter wählen den Slot **binär**, Slot 0 ist also nicht unbedingt „alle Schalter aus“. Am besten notiert man sich die Belegung der eigenen Kollektion.

Auf dem III-B laufen nicht alle Images: TOS 4.04 braucht einen Falcon-Core, und dafür ist das FPGA des III-B zu klein.

## 4. Einzelne Images (III-C und IV-B)

* **III-C:** Hier gibt es keine Kollektion. Man wählt den Slot mit den Schaltern SW1 2–4 und schreibt das Image mit `f-write 0 <datei>` hinein. Welches TOS in welchem Slot liegt, ist egal, gewählt wird es ohnehin über die Schalter.
* **IV-B:** Ab Core 20260409 mit aktueller AVR-Firmware lässt sich ein einzelner Slot mit `f-erase <slot>` und `f-write <slot> <datei>` austauschen.

## 5. Vorher ausprobieren

Ein neues TOS kann man testen, ohne den Flash anzufassen, siehe [Shadow-TOS](?p=Dokumentation/allgemeine_tipps#shadow-tos-tos-ausprobieren-ohne-zu-flashen).

## Quellen

* [umatthe/suska4](https://github.com/umatthe/suska4): `Tos/README.md`, `Documents/008_mkrom-b4.md`, `Documents/009_howto-emutos.md`, `Documents/010_howto-patch-tos404.md`
* [umatthe/emutos-suska](https://github.com/umatthe/emutos-suska/tree/suska), Branch `suska`: `localconf.h.cur`, `.dbg`, `.cli`, `.etos`, `makeall`
* Daten-CD Suska-III-B (Januar 2022): `tos_suska-iii-b_bf.txt`
