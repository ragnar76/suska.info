FPGA-Shell
---
description: Die FPGA-Shell der Suska-Boards: Verbindung, Terminal und Befehle
status: 200
order: 10
os: linux
---
Die **FPGA-Shell** ist die Firmware auf dem AVR-Mikrocontroller der Suska. Sie läuft über eine serielle Schnittstelle und kann:

* das Board einschalten und das FPGA initialisieren (III-B, IV-B)
* PS/2-Tastatur und -Maus bedienen (III-B, IV-B)
* den **Config-Flash** mit einem neuen FPGA-Core beschreiben
* den **TOS-Flash** mit Betriebssystemen füllen
* Debug- und Testfunktionen ausführen

Auf dem III-B und IV-B ist die Shell Pflicht und ab Werk installiert. Auf dem III-C ist sie optional und muss evtl. erst auf den SDCard-Controller geflasht werden, siehe [AVR flashen](?p=Dokumentation/avr_flashen).

## 1. Verbindung herstellen

Man braucht einen **USB-Seriell-Adapter** (UART, z. B. mit FT232 oder CP2102, oder den [Downloadadapter](?p=Suska_IV-B/zubehoer#downloadadapter) von Inventronik, der an alle Suskas passt) und eine SD-Karte mit **FAT16 oder FAT32** (max. 32 GB).

| Board | Anschluss | SD-Karte |
|---|---|---|
| III-C | SDC_DEBUG (X43): Pin 1 TxD, Pin 2 RxD, Pin 3 GND | SD-Slot X41 (Platinenunterseite) |
| III-B | 3-poliger UART-Anschluss | SD-Slot (normale Größe), dieselbe Karte wie die Festplatte |
| IV-B | AVR-Debug | AVR-µSD-Slot (microSD, Lötseite) |

Hat der Adapter einen Spannungsschalter, stellt man ihn auf **5 V**. TxD des Adapters gehört an RxD des Boards und umgekehrt.

Die Karte für die Shell muss **normal formatiert** sein (MBR, FAT16 oder FAT32 mit 512-Byte-Sektoren), sonst meldet sie beim Start einen [Fehler](#fehlermeldungen-beim-start). Bei der IV-B hat die Shell mit dem AVR-µSD-Slot eine eigene microSD-Karte. Die Festplatte des Atari steckt im Slot „SD-Card“, siehe [zwei SD-Slots](?p=Suska_IV-B/anschluesse#zwei-sd-slots). Beim III-C ist die Festplatte eine CF-Karte, die SD-Karte gehört allein der Shell. Beim III-B liegen Shell-Dateien und Festplatte auf derselben SD-Karte.

## 2. Terminal einstellen

* **38400 Baud, 8N1** (8 Datenbits, keine Parität, 1 Stoppbit)
* kein Hardware-Handshake
* Local Echo **an**

Nur wer am MFP-UART eine EmuCON benutzt, schaltet Local Echo dort besser aus.

Unter Linux geht das z. B. so:

```
picocom -b 38400 -c /dev/ttyUSB0
```

`-c` schaltet das Local Echo ein. Mit `minicom -D /dev/ttyUSB0 -b 38400` geht es auch, dort schaltet man Local Echo mit Strg+A und dann E ein. Unter Windows nimmt man z. B. Tera Term oder PuTTY.

Den Adapter am besten **vor** dem Einschalten anschließen, dann sieht man die Startmeldung. Erscheint der Prompt `fpga-shell:>` nicht, einmal Return drücken.

## 3. Befehle

`help` listet alle verfügbaren Befehle auf.

#### Allgemein

| Befehl | Funktion |
|---|---|
| `info` | Infos zu FPGA-Core und Firmware |
| `ls` | Inhalt der SD-Karte anzeigen |
| `cat datei.txt` | Datei als Text anzeigen |
| `hex datei.bin` | Datei als Hexdump anzeigen |
| `do datei.bat` | Befehle aus einer Datei ausführen |
| `reset` | III-B und IV-B: System ausschalten (wieder einschalten mit `#`). III-C: AVR neu starten, SD-Karte neu einlesen |
| `res 0/1/2` | Reset-Pin des FPGA: 0 = inaktiv, 1 = aktiv, 2 = Puls von 0,5 s |
| `cres 0/1/2` | Core-Reset-Pin des FPGA, Werte wie bei `res` |

Liegt auf der SD-Karte eine Datei **`init.txt`**, wird sie beim Einschalten automatisch wie mit `do` ausgeführt, siehe [unten](#4-automatisch-beim-start-init-txt).

#### Config-Flash (FPGA-Core)

| Befehl | Funktion |
|---|---|
| `as-getid` | Typ des Config-Flash anzeigen |
| `as-read backup.rbf` | Inhalt des Config-Flash als Datei sichern |
| `as-write core.rbf` | Core aus einer `.rbf`-Datei in den Config-Flash schreiben |

Nach `as-write` das Board aus- und wieder einschalten, damit das FPGA den neuen Core lädt.

#### TOS-Flash

| Befehl | Funktion |
|---|---|
| `f-dump offset anzahl` | Hexdump des Flash (Anzahl in 16-Bit-Worten) |
| `f-read offset anzahl datei` | Flash-Bereich als Datei sichern |
| `f-erase` | ganzen Flash löschen (IV-B: `f-erase all` bzw. `f-erase <slot>`) |
| `f-write offset datei` | Datei ab Offset in den Flash schreiben (IV-B: auch `f-write <slot> datei`) |

Wie man das TOS je Board flasht, unterscheidet sich deutlich. Details stehen auf den Board-Seiten:

* [Suska III-C flashen](?p=Suska_III-C/flashen): 8 Slots über die Schalter SW1 2–4, jeder Slot einzeln
* [Suska III-B flashen](?p=Suska_III-B/flashen): eine TOS-Kollektion mit 16 Slots am Stück
* [Suska IV-B flashen](?p=Suska_IV-B/flashen): Kollektion oder ab Core 20260409 einzelne Slots

#### Sonstiges

Weitere Befehle wie `puzzle` (Benchmark), `sd` (Dateiserver für den Multicomp-Core) oder `r-write` sind zum Testen gedacht. Sie können den normalen Betrieb stören, z. B. funktioniert die PS/2-Tastatur dann nicht.

## 4. Automatisch beim Start: `init.txt`

Liegt im Hauptverzeichnis der Shell-Karte eine Datei **`init.txt`**, arbeitet die Shell sie beim Einschalten ab, genau wie mit `do`. So kann man z. B. die Versionen anzeigen oder eine eigene Begrüßung ausgeben.

* **Die `init.txt` wird nach dem Start gelöscht.** Sie läuft also nur einmal. Wer sie beim nächsten Einschalten wieder haben will, muss sie neu auf die Karte kopieren.
* **Ein Befehl pro Zeile.** Erlaubt ist alles, was man auch von Hand eintippen kann.
* **Jede Zeile wird vor dem Ausführen in spitzen Klammern angezeigt**, z. B. `<info>`.
* **Leere Zeilen** schaden nicht, erscheinen aber als `<>`. Das passiert auch durch den Zeilenumbruch nach dem letzten Befehl. Wer das vermeiden will, speichert die Datei ohne abschließenden Zeilenumbruch, z. B. mit `printf`.
* **Einen `echo`-Befehl gibt es nicht.** Text gibt man aus, indem man eine zweite Datei mit `cat` anzeigt. `cat` schreibt vorher zwei Diagnosezeilen (`Parameter:` und `Para filename:`).
* **Zeilen höchstens 78 Zeichen breit**, sonst bricht das Terminal bei 80 Spalten um. Bei Dateien mit Windows-Zeilenenden (CR/LF) besser 77.

> **Achtung:** Befehle, die etwas schreiben oder löschen (`f-erase`, `f-write`, `as-write`), haben in der `init.txt` nichts zu suchen. Sie liefen beim Einschalten ohne Rückfrage, bevor man eingreifen kann.

### Beispiel

Die `init.txt` erzeugt man unter Linux am einfachsten so, dann fehlt auch der Zeilenumbruch am Ende:

```
printf 'info\ncat hallo.txt' > init.txt
```

In der `hallo.txt` steht die Begrüßung:

```
+----------------------------------------------------------+
|                                                          |
|               Hallo von meiner Suska IV-B!               |
|                                                          |
+----------------------------------------------------------+
```

Beim nächsten Einschalten erscheint dann nach der Startmeldung (gekürzt), danach ist die `init.txt` von der Karte verschwunden:

```
<info>
ATMEGA-Version: 20250729
FPGA-Coretype: 07 30 (Suska-III/IV-B* FALCON WF68K30)
FPGA-Version: 20251224
<cat hallo.txt>
Parameter: hallo.txt
Para filename: hallo.txt
+----------------------------------------------------------+
|                                                          |
|               Hallo von meiner Suska IV-B!               |
|                                                          |
+----------------------------------------------------------+
*** Suska-III-BF FPGA-Shell ***
BF fpga-shell:>
```

Ausprobiert auf einer IV-B mit AVR-Firmware 20250729. Die IV-B meldet sich dabei als „Suska-III-BF FPGA-Shell“. So heißt die Firmware, die sie verwendet.

### Fehlermeldungen beim Start

Kann die Shell die `init.txt` nicht öffnen, steht in der Startmeldung z. B.:

```
Error: Unable to open:  fres=4
FPGA Default init-File (init.txt) failed
```

Die Shell startet trotzdem ganz normal. Die Zahl hinter `fres` verrät, woran es lag:

| `fres` | Bedeutung | Was tun |
|---|---|---|
| 3 | Karte nicht bereit | Karte stecken bzw. neu stecken |
| 4 | keine `init.txt` auf der Karte | nichts, wenn man keine will |
| 13 | **kein lesbares FAT-Dateisystem** | Karte normal mit FAT16/FAT32 formatieren |

<!-- Bildquelle: eigener Screenshot (minicom an einer Suska IV-B, Dezember 2026).
     Unten abgeschnitten, damit die leere Terminalfläche wegfällt. -->
<figure class="page-figure">
<img src="assets/images/fpga-shell-startmeldung.png" width="1200" height="417" loading="lazy" title="Startmeldung der FPGA-Shell mit fres=13" alt="Terminalfenster mit minicom bei 38400 Baud 8N1. Die Startmeldung der FPGA-Shell einer Suska IV-B zeigt die Versionen von AVR-Firmware und FPGA-Core, darunter die Zeilen Error: Unable to open: fres=13 und FPGA Default init-File (init.txt) failed. Danach meldet sich trotzdem der Prompt BF fpga-shell und erkennt Tastatur und Maus.">
<figcaption>Startmeldung mit <code>fres=13</code>: Die Karte im AVR-µSD-Slot hatte kein lesbares FAT-Dateisystem. · Screenshot: eigene IV-B</figcaption>
</figure>

## Quellen

* [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/006_firmware-userguide.md`
* Mails
* eigene Tests an einer IV-B (Dezember 2026): `init.txt`, Fehlercodes
