Flashen des AVR
---
description: Wie man die AVR-Mikrocontroller der Suska-Boards mit avrdude flasht
status: 200
order: 20
os: linux
---
Auf jeder Suska sitzt mindestens ein AVR-Mikrocontroller von Atmel. Auf ihm läuft die Firmware, also die **FPGA-Shell**. Diese Seite erklärt das Flashen allgemein. Die passenden Dateien, Fuses und Stecker stehen auf den Seiten der einzelnen Boards:

* [Suska III-C flashen](?p=Suska_III-C/flashen)
* [Suska III-B flashen](?p=Suska_III-B/flashen) (auch III-BF)
* [Suska IV-B flashen](?p=Suska_IV-B/flashen)

## 1. Was man braucht

* einen **AVR-ISP-Programmer**, z. B. AVRISP mkII oder einen kompatiblen Clone (USBasp geht auch, dann `-c usbasp`)
* **avrdude**, unter Linux meist über die Paketverwaltung (`sudo apt install avrdude`), unter Windows als `avrdude.exe`
* die Firmware als `.hex`-Datei aus dem Repository [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware) (Verzeichnis `bin/`)

## 2. Welcher AVR, welche Fuses?

| Board | Controller | Chip | Lock | LFuse | HFuse | EFuse | Firmware |
|---|---|---|---|---|---|---|---|
| III-C | SDCard-Controller | ATmega644, 16 MHz | `0x3F` | `0xE0` | `0xD4` | `0xFF` | `sdc-c.hex` |
| III-C | System-Controller | ATmega16, 8 MHz | `0x3F` | `0xFF` | `0xDF` | – | Legacy |
| III-C | PS/2-Controller | ATmega16, 4 MHz | `0x3F` | `0xDF` | `0x45` | – | Legacy |
| III-B | System-Controller | ATmega644, 8 MHz | `0x3F` | `0xE7` | `0xD9` | `0xFF` | `system-b.hex` |
| III-BF | System-Controller | ATmega649a, 16 MHz | `0x3F` | `0xEF` | `0xD7` | `0xFF` | `system-bf.hex` |
| IV-B | System-Controller | ATmega649, 16 MHz | `0x3F` | `0xEF` | `0xD7` | `0xFF` | `system-bf.hex` |

Beim III-C flasht man normalerweise nur den SDCard-Controller. System- und PS/2-Controller laufen mit der Legacy-Firmware und müssen nicht angefasst werden.

## 3. Bevor es losgeht

<div class="alert alert-warning" role="alert">
<strong>Keine SD-Karte einstecken!</strong> Der ISP-Anschluss und die SD-Karte benutzen dieselben Leitungen des AVR. Mit eingesteckter Karte klappt das Programmieren nicht.
</div>

* Board ausschalten, ISP-Kabel anstecken. **Auf Pin 1 achten:** Am Flachbandkabel ist er rot markiert. Die Pinbelegung der 6- und 10-poligen ISP-Stecker steht im Artikel [AVR In System Programmer](https://www.mikrocontroller.net/articles/AVR_In_System_Programmer) auf mikrocontroller.net.
* Board einschalten.
* Bei `-c` gibt man den eigenen Programmer an. `avrispmkII` passt zu den meisten Clones.

## 4. Fuses prüfen

avrdude hat einen Terminalmodus (`-t`), in dem man die Fuses lesen kann:

```
avrdude -c avrispmkII -p m644 -P usb -t
avrdude> r lfuse
avrdude> r hfuse
avrdude> r efuse
avrdude> quit
```

Für die BF- und IV-B-Boards nimmt man `-p m649 -F`. Das `-F` ist nötig, weil avrdude die Signatur des ATmega649 sonst ablehnt.

Stimmen die Werte mit der Tabelle oben überein, kann man direkt zu Schritt 6 springen.

## 5. Fuses setzen (nur falls abweichend)

Beispiel für den SDC-AVR des III-C:

```
avrdude -c avrispmkII -p m644 -P usb -t
avrdude> w lf 0 0xe0
avrdude> w hf 0 0xd4
avrdude> w ef 0 0xff
avrdude> quit
```

**Fabrikneuer AVR:** Ab Werk läuft ein AVR mit 1 MHz. Für die Fuses braucht avrdude dann zusätzlich `-B 10`, damit der SPI-Takt auf etwa 100 kHz sinkt. Sind die Fuses gesetzt, läuft der AVR mit 8 bzw. 16 MHz und man lässt `-B 10` wieder weg.

<div class="alert alert-danger" role="alert">
Falsche Fuses können den AVR unbrauchbar machen, z. B. wenn SPIEN gelöscht oder eine nicht vorhandene Taktquelle gewählt wird. Nur die Werte aus der Tabelle verwenden!
</div>

## 6. Firmware flashen

```
avrdude -c avrispmkII -p m644 -P usb -U f:w:sdc-c.hex
```

bzw. für BF und IV-B:

```
avrdude -c avrispmkII -p m649 -P usb -F -U f:w:system-bf.hex
```

avrdude löscht den Chip, schreibt die Firmware und liest sie zur Kontrolle zurück. Am Ende sollte `flash verified` und `Fuses OK` stehen.

## 7. Danach

ISP-Kabel abziehen, SD-Karte wieder einstecken und das Board neu starten. Ob die Firmware läuft, sieht man an der [FPGA-Shell](?p=Dokumentation/fpga-shell).
