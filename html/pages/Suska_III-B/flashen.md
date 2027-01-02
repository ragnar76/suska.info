Suska III-B flashen
---
description: AVR-Firmware, FPGA-Core und TOS beim Suska-III-B flashen
status: 200
order: 30
os: linux
siehe: Dokumentation/avr_flashen, Dokumentation/fpga-shell, Dokumentation/quartus_flashen
---
Diese Anleitung beschreibt, wie man beim Suska-III-B die AVR-Firmware, den FPGA-Core und die TOS-Images einspielt.

## Überblick

| Was | Wo liegt es | Womit |
|---|---|---|
| AVR-Firmware (FPGA-Shell) | System-Controller (ATmega644) | AVR-ISP-Programmer + avrdude |
| FPGA-Core | Config-Flash | FPGA-Shell (`.rbf`) oder ByteBlaster (`.pof`/`.sof`) |
| TOS | TOS-Flash (16 Slots à 512 KB) | FPGA-Shell (`f-*`-Befehle) |

Beim III-B ist die FPGA-Shell **Pflicht**. Der System-Controller schaltet das Board ein, initialisiert das FPGA, bedient PS/2-Tastatur und -Maus und flasht Config- und TOS-Flash. Die Firmware ist ab Werk installiert.

Quellcode und Binaries der Firmware liegen im Repository [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware) im Verzeichnis `bin/`.

## Benötigtes Werkzeug

- USB-Seriell-Adapter (UART), z. B. der [Downloadadapter](?p=Suska_III-B/zubehoer#downloadadapter)
- SD-Karte, FAT16 oder FAT32, max. 32 GB, für den SD-Slot (normale Größe); dieselbe Karte dient auch als Festplatte
- Terminalprogramm, eingestellt auf **38400 Baud, 8N1**, Local Echo an
- für die AVR-Firmware: AVR-ISP-Programmer (z. B. AVRISP mkII) und avrdude
- optional: ByteBlaster / USB-Blaster mit Quartus: **Quartus II 13.0** (Cyclone III)

## 1. Verbindung zur FPGA-Shell

Die FPGA-Shell liegt am **3-poligen UART-Anschluss**.

Beim **Suska-III-B** teilt sich dieser Anschluss die Leitungen mit der Tastatur. Die Shell läuft deshalb nicht dauerhaft:

1. Terminal anschließen und öffnen, **bevor** man einschaltet.
2. Board einschalten.
3. Sobald die Shell dazu auffordert, **schnell eine Taste drücken**. Dann bleibt das Board in der Shell.
4. Mit `reset` und anschließend `#` startet das Board wieder normal. Am ausgeschalteten Board schaltet `#` es ein.

Ältere B-Firmware bootete nur mit angeschlossener PS/2-Tastatur und -Maus. Seit 2022 gibt es eine Firmware, die das behebt.

Zu den Befehlen der Shell:
- `reset` schaltet das System aus.
- Mit der Taste `#` wird es wieder eingeschaltet.
- Eine Datei `init.txt` auf der SD-Karte wird beim Einschalten automatisch ausgeführt.

## 2. AVR-Firmware flashen

Das ist nur nötig, wenn die Firmware fehlt oder aktualisiert werden soll. Der AVR-ISP-Programmer kommt an den Stecker **ISP_SYSCTRL**. **Beim Flashen darf keine SD-Karte stecken**, weil ISP und SD-Karte sich die Leitungen teilen. Solange der Programmer angeschlossen ist, gibt es auch keinen Zugriff auf die SD-Karte bzw. Festplatte.

> **Fabrikneuer AVR:** Ein AVR mit Werkseinstellung läuft mit 1 MHz. Dann zusätzlich `-B 10` angeben, damit avrdude den SPI-Takt auf etwa 100 kHz senkt. Mit den Suska-Fuses läuft der AVR mit 8 bzw. 16 MHz, dann ist `-B 10` nicht mehr nötig. Als Erstes setzt man bei einem neuen AVR die Fuses.

### Suska-III-B (ATmega644, 8 MHz)

```
avrdude -c avrispmkII -p m644 -P usb -U f:w:bin/suska-iii-b/system-b.hex
```

| Lock | LFuse | HFuse | EFuse |
|---|---|---|---|
| `0x3F` | `0xE7` | `0xD9` | `0xFF` |

Die Setup-Procedure von 2016 nennt als Alternative HFuse `0xC9`. Damit ist der Watchdog immer aktiv (WDTON).

### Fuses prüfen oder setzen

Im Terminalmodus von avrdude (`-t`):

```
avrdude -c avrispmkII -p m644 -P usb -t
avrdude> r lfuse
avrdude> r hfuse
avrdude> r efuse
avrdude> w lf 0 0xe7      # nur falls abweichend, Werte aus der Tabelle
avrdude> w hf 0 0xd9
avrdude> w ef 0 0xff
avrdude> quit
```

## 3. FPGA-Core flashen

### Variante A: über die FPGA-Shell (`.rbf`)

1. Die `.rbf`-Datei auf die SD-Karte kopieren und die Karte in den SD-Slot stecken.
2. In der Shell:
   ```
   ls                    # Datei vorhanden?
   as-read backup.rbf    # aktuellen Core sichern
   as-write <core>.rbf   # neuen Core schreiben
   reset                 # Board ausschalten
   #                     # Board einschalten
   ```

Zeigt `info` danach „Unknown Core“ an, hilft ein weiterer Kaltstart. Nach dem Programmieren war die AVR-Seite dann noch nicht synchron.

### Variante B: mit ByteBlaster und Quartus

| Datei | Anschluss | Wirkung |
|---|---|---|
| `.pof` | Active Serial | dauerhaft im Config-Flash |
| `.sof` | JTAG | direkt ins FPGA, nur bis zum nächsten Ausschalten |

Im Quartus-Programmer den passenden Modus wählen (Active Serial oder JTAG) und den Haken bei **„Program/Configure“** setzen.

Auf der Daten-CD vom Januar 2022 liegen die B-Cores der Version 2K21A als `.pof` und `.sof`, jeweils für 68K00, 68K10 und 68K30L, mit und ohne Floppy (z. B. `SUSKA-III-B-68K00-noFloppy-2K21A.pof`).

> **Tipp:** Die Cores mit Floppy-Emulation sind beim B-Board wackelig. Besser ist ein Core **ohne** Floppy. Bei aktiver Floppy muss man nach jedem Kaltstart einmal `C` drücken, um von der Festplatte zu booten.

## 4. TOS flashen

Die Shell hat Zugriff auf den **ganzen** TOS-Flash. Man schreibt deshalb eine einzige Datei, die bis zu 16 TOS-Images à 512 KB hintereinander enthält, die sogenannte TOS-Kollektion.

1. Die Kollektion (z. B. `tosfile.img`) auf die SD-Karte kopieren und die Karte in den SD-Slot stecken.
2. Den Flash löschen:
   ```
   f-erase
   ```
3. Die Kollektion ab Adresse 0 schreiben:
   ```
   f-write 0 tosfile.img
   ```

Einzelne Slots lassen sich nicht überschreiben. Für eine Änderung löscht man alles und schreibt die Kollektion neu.

Eine eigene Kollektion baut man, indem man 16 Images à 512 KB aneinanderhängt. Leere Slots füllt man mit einer 512-KB-Leerdatei. Ausführlich mit Auffüllen und Prüfen steht das unter [TOS-Images erstellen](?p=Dokumentation/tos_images):

```
cat kos104de.img tos100de.img tos104de.img ... etoscli.img > tosfile.img
```

### Belegung der Standard-TOS-Kollektion

Die Belegung hat sich zwischen den Versionen geändert. Maßgeblich ist die Textdatei, die zur jeweiligen Kollektion gehört. Die Tabelle zeigt den aktuellen Stand aus dem suska4-Repository. Die Daten-CD von 2022 hatte z. B. noch `etos101` auf 1000, nichts auf 1001 und `etoscli-k30` auf 1011.

| Schalter 3–6 | TOS | Offset |
|---|---|---|
| 0000 | kos104de | 0x000000 |
| 0001 | tos100de | 0x080000 |
| 0010 | tos104de | 0x100000 |
| 0011 | tos104uk | 0x180000 |
| 0100 | tos206de | 0x200000 |
| 0101 | tos206uk | 0x280000 |
| 0110 | tos306bf | 0x300000 |
| 0111 | tos404bf | 0x380000 |
| 1000 | etos130 | 0x400000 |
| 1001 | tos404bf-68k30l | 0x480000 |
| 1010 | tos404 | 0x500000 |
| 1011 | leer | 0x580000 |
| 1100 | leer | 0x600000 |
| 1101 | etoscurr | 0x680000 |
| 1110 | etosdebug | 0x700000 |
| 1111 | etoscli | 0x780000 |

Die Slots `0111`, `1001`, `1010` (TOS 4.04) und `1110` (etosdebug) sind auf dem III-B nicht nutzbar. TOS 4.04 braucht einen Falcon-Core, und dafür ist das FPGA des III-B zu klein.

## 5. Config-Schalter des B-Boards

Schalter 1 ist der linke. Die Schalter sind gegen Masse geschaltet, deshalb gilt: **On = 0, Off = 1**.

**Schalter 1–2: Videomodus**

| Pegel 1–2 | Modus |
|---|---|
| 11 | RGB-Farbmonitor (15 kHz @ 50 Hz) |
| 10 | VGA-Farbmonitor (31 kHz @ 50 Hz) |
| 01 | 72-Hz-kompatible Modi (35 kHz) |
| 00 | Monochrom bzw. VGA monochrom |

Diese Belegung gilt für die aktuellen Cores. Ende 2021 hat Wolfgang die Config-Schalter neu sortiert, damit sie bei den STE- und Falcon-Cores gleich sind. Ältere Cores nutzen noch die alte Belegung aus der Readme der Daten-CD (November 2020): 11 reserviert, 10 = 320×200×4 mit 72 Hz, 01 = 320×200×4 mit 50/60 Hz, 00 = Multisync 72 Hz monochrom.

**Tasten:** Die lange Taste kurz drücken schaltet ein und aus. Die kurze Taste löst einen Systemreset aus.

**Schalter 3–6: TOS-Slot**

Die Schalter 3–6 wählen binär den TOS-Slot. Schalter 3 ist das höchstwertige Bit (MSB), Schalter 6 das niedrigstwertige (LSB).

Beispiel: Off, Off, On, Off ergibt `1101`, also **etoscurr**.

Weitere Eigenheiten des B-Boards:
- **68000/68010:** Beim 68k10-Core wird der Modus über die Adresse gewählt. Ein TOS bei 0xFC0000 läuft als 68000, eines bei 0xE00000 als 68010.
- **ALTRAM** wird nur in den oberen Slots aktiviert. Laut Quellcode muss die Schalterstellung größer als `1010` sein. EmuTOS zeigt dann 14 MB RAM und 16 MB ALTRAM an.

## 6. TOS testen ohne Flashen (Shadow-TOS)

Ein TOS lässt sich auch ins RAM hinter dem ROM laden, ohne den Flash zu ändern. Es bleibt aktiv, bis man das Board ausschaltet.

1. Die Ordner `SHADOW`, `CART` und `TOS` vom Suska-HD-Image nach `C:\` kopieren.
2. Ein `SH-*.PRG` aus `C:\SHADOW` starten. `SH-ETCUR.PRG` lädt zum Beispiel ein aktuelles EmuTOS, das auch mit HDRUTIL zusammenarbeitet.
3. Zurück zum geflashten TOS geht es mit `COLDROM.PRG` oder durch Aus- und Einschalten.

Mit `TESTTOS.PRG` lässt sich ein eigenes Image `C:\TESTTOS.IMG` testen.

## Quellen

- [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/005_firmware-readme.md`, `006_firmware-userguide.md`, `012_shadow_ram.md`
- Mails (2022, 2024)
- Suska-III-B setup procedure, Rev. 1.0 (Inventronik, 2016): Fuses, `-B 10`
- Daten-CD Suska-III-B (Januar 2022): `readme.txt`, `userguide.txt`, `tos_suska-iii-b_bf.txt`, Cores 2K21A
