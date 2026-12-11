FPGA-Shell
---
description: Die FPGA-Shell der Suska-Boards: Verbindung, Terminal und Befehle
status: 200
order: 10
os: linux
---
Die **FPGA-Shell** ist die Firmware auf dem AVR-Mikrocontroller der Suska. Sie läuft über eine serielle Schnittstelle und kann:

* das Board einschalten und das FPGA initialisieren (III-B, III-BF, IV-B)
* PS/2-Tastatur und -Maus bedienen (III-B, III-BF, IV-B)
* den **Config-Flash** mit einem neuen FPGA-Core beschreiben
* den **TOS-Flash** mit Betriebssystemen füllen
* Debug- und Testfunktionen ausführen

Auf dem III-B, III-BF und IV-B ist die Shell Pflicht und ab Werk installiert. Auf dem III-C ist sie optional und muss evtl. erst auf den SDCard-Controller geflasht werden, siehe [AVR flashen](?p=Dokumentation/avr_flashen).

## 1. Verbindung herstellen

Man braucht einen **USB-Seriell-Adapter** (UART, z. B. mit FT232 oder CP2102, oder den [Downloadadapter](?p=Suska_IV-B/zubehoer#downloadadapter) von Inventronik, der an alle Suskas passt) und eine SD-Karte mit **FAT16 oder FAT32** (max. 32 GB).

| Board | Anschluss | SD-Karte |
|---|---|---|
| III-C | SDC_DEBUG (X43): Pin 1 TxD, Pin 2 RxD, Pin 3 GND | SD-Slot |
| III-B / BF | 3-poliger UART-Anschluss | unterer SD-Slot |
| IV-B | AVR-Debug | AVR-µSD-Slot |

Hat der Adapter einen Spannungsschalter, stellt man ihn auf **5 V**. TxD des Adapters gehört an RxD des Boards und umgekehrt.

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
| `reset` | III-B/BF und IV-B: System ausschalten (wieder einschalten mit `#`). III-C: AVR neu starten, SD-Karte neu einlesen |
| `res 0/1/2` | Reset-Pin des FPGA: 0 = inaktiv, 1 = aktiv, 2 = Puls von 0,5 s |
| `cres 0/1/2` | Core-Reset-Pin des FPGA, Werte wie bei `res` |

Liegt auf der SD-Karte eine Datei **`init.txt`**, wird sie beim Einschalten automatisch wie mit `do` ausgeführt.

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

## Quellen

* [umatthe/suska4](https://github.com/umatthe/suska4): `Documents/006_firmware-userguide.md`
* Mails
