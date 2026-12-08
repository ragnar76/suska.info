Suska III-C flashen
---
description: AVR-Firmware, FPGA-Core und TOS beim Suska-III-C flashen
status: 200
order: 30
os: linux
---
<div class="alert alert-secondary" role="alert">
Allgemeines zu den Werkzeugen steht in der Dokumentation: <a href="?p=Dokumentation/avr_flashen">AVR flashen</a>, <a href="?p=Dokumentation/fpga-shell">FPGA-Shell</a> und <a href="?p=Dokumentation/quartus_flashen">Quartus</a>.
</div>

Diese Anleitung beschreibt, wie man beim Suska-III-C die AVR-Firmware, den FPGA-Core und die TOS-Images einspielt.

## Überblick

Beim Suska-III-C gibt es drei Dinge, die man flashen kann:

| Was | Wo liegt es | Womit |
|---|---|---|
| AVR-Firmware (FPGA-Shell) | SDC-AVR (ATmega644) | AVR-ISP-Programmer + avrdude |
| FPGA-Core | Config-Flash (EPCS16) | FPGA-Shell (`.rbf`) oder ByteBlaster (`.pof`/`.sof`) |
| TOS | TOS-Flash (4 MB, 8 Slots) | FPGA-Shell (`f-*`-Befehle) |

Auf dem Board sitzen drei AVRs:

| Controller | Chip | Lock | LFuse | HFuse | EFuse |
|---|---|---|---|---|---|
| System-Controller | ATmega16, 8 MHz | `0x3F` | `0xFF` | `0xDF` | – |
| PS/2-Controller | ATmega16, 4 MHz | `0x3F` | `0xDF` | `0x45` | – |
| **SDCard-Controller (SDC-AVR)** | ATmega644, 16 MHz | `0x3F` | `0xE0` | `0xD4` | `0xFF` |

Diese Anleitung behandelt nur den SDC-AVR. System- und PS/2-Controller laufen mit der Legacy-Firmware (Ordner `suska-bc-legacy` im Repository [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware)) und müssen normalerweise nicht angefasst werden.

Beim Suska-III-C ist die FPGA-Shell **optional**. Einschalten und FPGA-Initialisierung übernimmt der System-Controller. Mit der FPGA-Shell auf dem SDC-AVR kann man Cores und TOS aber bequem von der SD-Karte flashen, ganz ohne Quartus. Ab Werk ist auf dem SDC-AVR oft **nichts** drauf.

### Programmier- und Debug-Anschlüsse

| Anschluss | Bezeichnung | Zweck |
|---|---|---|
| X42 | ISP_SDC | ISP des SDC-AVR (IC37) |
| X43 | SDC_DEBUG | UART des SDC-AVR, hier läuft die FPGA-Shell (Pin 1 TxD, 2 RxD, 3 GND) |
| X46 | ISP_SYSCTRL | ISP des System-Controllers (IC39) |
| X47 | SYSCTRL_DEBUG | UART des System-Controllers (Pin 1 TxD, 2 RxD, 3 GND) |
| X38 | ISP_PS2 | ISP des PS/2-Controllers (IC36) |
| X3 | ASISP | Active Serial (ByteBlaster/USB-Blaster, `.pof`) |
| – | JTAG | links neben ASISP (ByteBlaster/USB-Blaster, `.sof`) |

Beim ISP-Kabel auf die Polarität achten: Pin 1 ist am Flachbandkabel rot markiert.

## Benötigtes Werkzeug

- USB-Seriell-Adapter (UART), z. B. so einer, wie er an Raspberry Pis verwendet wird
- AVR-ISP-Programmer (z. B. AVRISP mkII oder ein kompatibler Clone), nur für die AVR-Firmware
- optional: Altera ByteBlaster / USB-Blaster mit **Quartus 13.0**. Ab 13.1 wird das FPGA des Boards nicht mehr unterstützt.
- SD-Karte, FAT16 oder FAT32, **max. 32 GB**. Lange Dateinamen sind erlaubt.
- Terminalprogramm, z. B. minicom (Linux/macOS) oder Tera Term (Windows)

## 1. Prüfen, ob schon eine Firmware auf dem SDC-AVR ist

1. Den UART-Adapter an **SDC_DEBUG (X43)** anschließen. Hat der Adapter einen Spannungsschalter, stellt man ihn auf **5 V**.
2. Terminal einstellen: **38400 Baud, 8N1**, kein Hardware-Handshake, Local Echo aus.
3. Board einschalten. Den Adapter vorher anschließen, sonst sieht man die Startmeldung nicht.

Läuft die Firmware, erscheint etwa Folgendes:

```
** UART-Init done **
** Button Init done **
** Init done **
BOOTAVR: SDC or FBOOT
ATMEGA-Version: 20211009
...
*** Suska-III-C FPGA-Shell ***
fpga-shell:>
```

Wenn nichts kommt, einmal Return drücken. Kommt dann immer noch kein Prompt, muss die Firmware geflasht werden (Abschnitt 2). Ein erster Hinweis ohne Werkzeug: Ist die Lötbrücke **SJ9** offen, ist höchstwahrscheinlich keine Firmware drauf (siehe Fehlerbehebung am Ende).

## 2. AVR-Firmware flashen (SDC-AVR)

> **Wichtig:** ISP-Anschluss und SD-Karte benutzen dieselben Pins. Beim Flashen **darf keine SD-Karte stecken.**

Den ISP-Programmer an **ISP_SDC** anschließen. Die Pinbelegung des 6- und 10-poligen ISP-Steckers findet man im Artikel [AVR In System Programmer](https://www.mikrocontroller.net/articles/AVR_In_System_Programmer) auf mikrocontroller.net.

Bei `-c` gibt man den eigenen Programmer-Typ an. `avrispmkII` passt zu den meisten Clones.

### 2.1 Fuses prüfen

```
avrdude -c avrispmkII -p m644 -P usb -t
avrdude> r lfuse
avrdude> r hfuse
avrdude> r efuse
avrdude> quit
```

Sollwerte:

| Fuse | Wert |
|---|---|
| lfuse | `0xe0` |
| hfuse | `0xd4` |
| efuse | `0xff` |

> **Fabrikneuer AVR:** Ein AVR mit Werkseinstellung läuft mit 1 MHz. Dann zusätzlich `-B 10` angeben, damit avrdude den SPI-Takt auf etwa 100 kHz senkt. Sind die Fuses einmal gesetzt, ist das nicht mehr nötig.

### 2.2 Fuses setzen (nur falls abweichend)

```
avrdude -c avrispmkII -p m644 -P usb -t
avrdude> w lf 0 0xe0
avrdude> w hf 0 0xd4
avrdude> w ef 0 0xff
avrdude> quit
```

### 2.3 Firmware flashen

```
avrdude -c avrispmkII -p m644 -P usb -U f:w:sdc-c.hex
```

Die aktuelle `sdc-c.hex` liegt im Repository [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware) unter `bin/suska-iii-C/`.

avrdude löscht den Chip, schreibt rund 62 KB und prüft sie anschließend. Am Ende sollte `flash verified` und `Fuses OK` stehen.

Danach den ISP-Programmer abziehen, SD-Karte einlegen und wie in Abschnitt 1 prüfen, ob der Prompt `fpga-shell:>` erscheint.

## 3. Funktionstest der FPGA-Shell

Vor dem ersten Flashen sollte man prüfen, ob alles erreichbar ist:

```
fpga-shell:> as-getid        # Config-Flash erkennen (erwartet: EPCS16, 0x00200000 Byte)
fpga-shell:> f-dump 0 100    # Anfang des TOS-Flash anzeigen
fpga-shell:> info            # Firmware- und Core-Version
fpga-shell:> ls              # Inhalt der SD-Karte
```

`help` zeigt alle Befehle. Wird die SD-Karte nicht gefunden, die Karte einmal ziehen und wieder stecken oder `reset` eingeben. `trace 3` zeigt zusätzliche Debug-Ausgaben.

## 4. FPGA-Core flashen

### Variante A: über die FPGA-Shell (`.rbf`), ohne Quartus

1. Die `.rbf`-Datei auf die SD-Karte kopieren und die Karte einlegen.
2. Zuerst den aktuellen Core sichern:
   ```
   fpga-shell:> as-read backup.rbf
   ```
3. Den neuen Core schreiben:
   ```
   fpga-shell:> as-write ste68k10.rbf
   ```
4. Board **aus- und wieder einschalten**, damit das FPGA den neuen Core lädt.
5. Mit `info` prüfen, ob der neue Core angezeigt wird.

Das ist langsamer als mit dem ByteBlaster, aber man braucht kein Quartus. Kaputtflashen kann man das Board so kaum. Schlimmstenfalls landet ein defektes Image im Config-Flash, das das FPGA nicht konfiguriert. Dann spielt man mit dem ByteBlaster ein funktionierendes Image ein.

### Variante B: mit ByteBlaster und Quartus 13.0

| Datei | Anschluss | Quartus-Modus | Wirkung |
|---|---|---|---|
| `.pof` | Active Serial | „Active Serial Programming“ | dauerhaft im Config-Flash |
| `.sof` | JTAG | „JTAG“ | direkt ins FPGA, nur bis zum nächsten Ausschalten |

Im Quartus-Programmer die Datei auswählen und den Haken bei **„Program/Configure“** setzen, sonst bleibt „Start“ ausgegraut.

Mit `.sof` kann man einen Core gefahrlos testen, weil der Flash unverändert bleibt.

## 5. TOS flashen

Der TOS-Flash ist ein 4-MB-Chip mit 8 Slots. Gewählt wird der Slot mit den Schaltern **SW1 2–4** (FLASH_OFFSET). Schalter 1 ist nicht angeschlossen.

| SW1-2 | SW1-3 | SW1-4 | Offset |
|---|---|---|---|
| Off | Off | Off | 0x000000 |
| Off | Off | On | 0x080000 |
| Off | On | Off | 0x100000 |
| Off | On | On | 0x180000 |
| On | Off | Off | 0x200000 |
| On | Off | On | 0x280000 |
| On | On | Off | 0x300000 |
| On | On | On | 0x380000 |

Wichtig dabei:

- Das FPGA sieht immer nur den gerade gewählten Slot.
- `f-erase` löscht immer den **ganzen** Flash, also alle Slots.
- Bereits beschriebene Slots kann man nicht überschreiben. Leere Slots lassen sich aber jederzeit nachträglich füllen.

### 5.1 Freien Slot suchen

Für jede Schalterstellung von SW1 2–4:

```
fpga-shell:> f-dump 0 100
```

Werden nur `ffff` angezeigt, ist der Slot leer. Dann:

```
fpga-shell:> f-write 0 etoscurr.img
```

### 5.2 Kein Slot frei: alles neu flashen

1. Alle gewünschten TOS-Images auf die SD-Karte kopieren.
2. `f-erase` ausführen und warten, bis der Flash gelöscht ist. Währenddessen blinkt eine LED.
3. Mit SW1 2–4 einen Slot wählen.
4. Mit `f-write 0 <imagefile>` das TOS flashen.
5. Schalterstellung und TOS notieren.
6. Ab Schritt 3 wiederholen, bis alle TOS-Images im Flash sind.

Zum Sichern eines Slots nimmt man `f-read <offset> <länge> <datei>`.

### 5.3 Alter Weg: suska-flasher über den System-Controller

Bevor es die FPGA-Shell gab, kam das TOS über den Bootloader des System-Controllers ins Flash. Das Benutzerhandbuch (Rev. 1.4) beschreibt das so:

1. USB-UART-Adapter an **SYSCTRL_DEBUG (X47)** anschließen.
2. System mit **SW7** einschalten.
3. SW7 erneut drücken und festhalten, dabei **SW8** (Core-Reset) kurz drücken.
4. SW7 loslassen. Die rote Boot-LED blinkt.
5. Innerhalb von etwa 3 s SW7 noch einmal kurz drücken. Die Boot-LED blinkt jetzt dauerhaft mit etwa 2 Hz. Abbrechen kann man mit SW8.
6. Am Linux-PC:
   ```
   ./suska-flasher -s -v /dev/ttyUSB0 etos512k.img       # Flash löschen und erstes TOS schreiben
   ./suska-flasher -s -n -v /dev/ttyUSB0 tos100de.img    # weiteres TOS, ohne Löschen; vorher Slot an SW1 wählen
   ```
7. Danach das Board ausschalten und das Kabel abziehen.

Das Programm `suska-flasher` liegt nicht in den gesammelten Unterlagen. Heute ist der Weg über die FPGA-Shell einfacher.

## 6. Alternative ohne Flashen: Shadow-TOS

Aktuelle Cores können ein TOS von der Festplatte resetfest ins RAM hinter dem ROM laden und das ROM danach abschalten. Das TOS bleibt aktiv, bis man den Strom ausschaltet. So kann man ein anderes TOS ausprobieren, ohne den Flash zu ändern.

1. Die Ordner `SHADOW`, `CART` und `TOS` vom Suska-HD-Image nach `C:\` kopieren.
2. Ein `SH-*.PRG` aus `C:\SHADOW` starten, z. B. `SH-ETCUR.PRG` für ein aktuelles EmuTOS.
3. Zurück zum geflashten TOS geht es mit `COLDROM.PRG`.

Mit `TESTTOS.PRG` lässt sich ein eigenes Image `C:\TESTTOS.IMG` testen. Auf die gleiche Weise lassen sich Module wie die Diagnose-Cartridge laden.

> **Hinweis:** Das Suska-C braucht lange, bis das RAM seinen Inhalt verliert. Wer zum geflashten TOS zurück will, indem er das Board ausschaltet, sollte ein bis zwei Minuten warten, bevor er wieder einschaltet.

## Quellen

- [umatthe/suska4](https://github.com/umatthe/suska4): `Documents/005_firmware-readme.md`, `006_firmware-userguide.md`, `012_shadow_ram.md`
- Mails von Udo Matthe (2021–2024)
- Benutzerhandbuch Suska-III-C, Rev. 1.4 (Inventronik, 2013): Anschlüsse, SW1-Tabelle, suska-flasher
- Suska-III-B setup procedure (Inventronik, 2016): `-B 10` bei fabrikneuem AVR

## Fehlerbehebung

- **Lötbrücke SJ9:** Ist sie offen, bekommt der SDC-AVR nur den 4-MHz-Takt des PS/2-Controllers. Ist sie geschlossen, liefert das FPGA den Takt (`SDC_AVR_CLK`, die Firmware ist für 16 MHz ausgelegt). Laut Udo ist eine offene SJ9 ein Indiz dafür, dass auf dem SDC-AVR noch keine Firmware ist. Liefert ein Core diesen Takt nicht korrekt, kann der SDC-AVR den Config-Flash nicht mehr programmieren. Dann SJ9 öffnen (Board vorher vom Strom trennen) oder den Core per ByteBlaster über Active Serial einspielen.

## Config-Schalter SW4 (Cores ab Dezember 2021)

Seit Dezember 2021 ist die Belegung für alle STE- und Falcon-Cores gleich. Schalter 1 ist der linke, On = 1.

| Schalter | Funktion |
|---|---|
| 1–2 | Video: `11` = 72-Hz-Modi, `10` = VGA Farbe, `01` = RGB-Monitor, `00` = Monochrom bzw. VGA mono (mit SM124 wirkungslos) |
| 3 | 68K10-Core: On = 68000, Off = 68010 (bei anderen Cores reserviert) |
| 4 | On = 14 MB RAM, Off = 4 MB RAM |
| 5 | On = ALTRAM (für ALTRAM-fähige Betriebssysteme) |
| 6 | On = OS bei 0x00E0, Off = OS bei 0x00FC |

Udos Einstellung für VGA, 14 MB und ALTRAM mit EmuTOS: 1 on, 2 off, 3 on, 4 on, 5 on, 6 on.

**Ältere Cores (vor 12/2021)** hatten eine andere Belegung: Schalter 1 = 68000/68010, Schalter 3–2 = Video (On-On Mono, On-Off 50/60 Hz, Off-On 72 Hz, Off-Off Legacy 320×200×4). Wer ältere Anleitungen liest, muss die Schalter 1–3 neu deuten.

TOS 2.06 verträgt sich nicht mit ALTRAM. Am stabilsten läuft ein aktuelles EmuTOS mit ALTRAM und dem 68k10-Core.
