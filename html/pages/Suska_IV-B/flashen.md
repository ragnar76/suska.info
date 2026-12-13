Suska IV-B flashen
---
description: AVR-Firmware, FPGA-Core und TOS beim Suska-IV-B flashen
status: 200
order: 30
os: linux
siehe: Dokumentation/avr_flashen, Dokumentation/fpga-shell, Dokumentation/quartus_flashen
---
Diese Anleitung beschreibt, wie man beim Suska-IV-B die AVR-Firmware, den FPGA-Core und die TOS-Images einspielt.

## Überblick

| Was | Wo liegt es | Womit |
|---|---|---|
| AVR-Firmware (FPGA-Shell) | ATmega649 (System-Controller) | AVR-ISP-Programmer am Stecker **AVR-ISP** |
| FPGA-Core | Config-Flash | FPGA-Shell (`.rbf`) oder USB-Blaster (`.pof`/`.sof`) |
| TOS | TOS-Flash (8 MB, 16 Slots à 512 KB) | FPGA-Shell (`f-*`-Befehle) |

Ab Werk ist das Board mit einem aktuellen Falcon-Core und einem aktuellen EmuTOS ausgeliefert. Flashen muss man nur für Updates.

Die Dateien gibt es im GitHub-Repository [{SUSKA4}](https://github.com/{SUSKA4}):
- `Configware/`: FPGA-Cores (`.rbf`, `.pof`, `.sof`)
- `Firmware/`: AVR-Firmware `system-bf.hex`
- `Tos/`: TOS-Kollektionen
- `HD-Images/`: SD-Karten-Image

## Vorbereitung

### Gehäuse öffnen

Für die Arbeit mit FPGA-Shell, ISP oder USB-Blaster muss das Gehäuse geöffnet werden. Die Config-Schalter (z. B. für den TOS-Slot) sind dagegen von außen durch die Öffnung **sys config** erreichbar.

1. Rückwand abnehmen.
2. Rändelmutter an der Klinkenbuchse abschrauben.
3. Platine nach hinten herausziehen.

### Anschlüsse auf der Platine

| Beschriftung | Zweck |
|---|---|
| **AVR-Debug** (3-polig) | UART zur FPGA-Shell |
| **AVR-ISP** (6-polig) | AVR-Firmware flashen |
| **Active Serial** (10-polig) | USB-Blaster, `.pof` in den Config-Flash |
| **JTAG** (10-polig) | USB-Blaster, `.sof` direkt ins FPGA |
| AVR-JTAG | **nicht nutzbar**, JTAG ist in den AVR-Fuses abgeschaltet |
| UART_MFP / UART_SCC | serielle Schnittstellen des Atari (je 38400 Baud) |
| Configuration (Schalter 1–10) | Config-Schalter, siehe unten |

### Tasten

- **rechte Taste:** lang drücken (ca. 2 s) schaltet ein bzw. aus, kurz drücken löst einen Falcon-Reset aus
- **Taste mit dem kurzen Betätiger:** setzt das FPGA zurück, wird normalerweise nicht gebraucht

### Werkzeug

- USB-Seriell-Adapter (UART), z. B. der [Downloadadapter](?p=Suska_IV-B/zubehoer#downloadadapter)
- µSD-Karte für den AVR-µSD-Slot, FAT16 oder FAT32
- Terminalprogramm, eingestellt auf **38400 Baud, 8N1**, Local Echo an
- für die AVR-Firmware: AVR-ISP-Programmer (z. B. AVRISP mkII) und avrdude
- optional: USB-Blaster mit Quartus Prime Lite. Das FPGA der IV-B ist ein Cyclone 10, deshalb braucht man hier eine aktuelle Version und nicht das 13.0 der III-Boards.

## 1. Verbindung zur FPGA-Shell

1. Den UART-Adapter an **AVR-Debug** anschließen.
2. Das Terminal mit 38400 Baud, 8N1 und Local Echo öffnen.
3. Das Board einschalten.

Nach dem Einschalten erscheint:

```
...
Input Voltage: 5.24V
ATMEGA-Version: 20250729
FPGA-Coretype: 07 30 (Suska-III/IV-B* FALCON WF68K30)
FPGA-Version: 20YYMMDD
...
*** Suska-III-BF FPGA-Shell ***
BF fpga-shell:>
```

Befehle der Shell:
- `help` zeigt alle Befehle.
- `info` zeigt Versionen und Eingangsspannung.
- `ls` zeigt den Inhalt der µSD-Karte.
- `reset` schaltet das Board aus.
- Die Taste `#` schaltet es wieder ein.

## 2. AVR-Firmware flashen

Das Suska-IV-B verwendet die Firmware `system-bf.hex` für einen ATmega649. Deshalb meldet sich die Shell als „Suska-III-BF“.

1. `system-bf.hex` aus `Firmware/` herunterladen und die Prüfsumme kontrollieren:
   ```
   md5sum system-bf.hex
   # 467d89d903db93e15de652836f81ee64
   ```
   Die Prüfsumme gilt für die Version, die zum Zeitpunkt dieser Anleitung im Repository lag. Bei einer neueren Firmware steht die aktuelle Summe in `Firmware/README.md`.
2. **Die µSD-Karte aus dem AVR-µSD-Slot entfernen.** ISP und SD-Karte teilen sich die Leitungen.
3. Den ISP-Programmer an **AVR-ISP** anschließen.
4. Flashen:
   ```
   avrdude -c avrispmkII -p m649 -P usb -F -U f:w:./system-bf.hex
   ```

Bei `-c` gibt man den eigenen Programmer-Typ an. Der Schalter `-F` ist nötig, weil avrdude die Signatur des ATmega649 sonst nicht akzeptiert.

### Fuses (nur bei Bedarf prüfen)

| Lock | LFuse | HFuse | EFuse |
|---|---|---|---|
| `0x3F` | `0xEF` | `0xD7` | `0xFF` |

Prüfen geht im Terminalmodus von avrdude:

```
avrdude -c avrispmkII -p m649 -P usb -F -t
avrdude> r lfuse
avrdude> r hfuse
avrdude> r efuse
```

Bei einem fabrikneuen AVR (Werkseinstellung 1 MHz) braucht avrdude zusätzlich `-B 10` für einen langsameren ISP-Takt, bis die Fuses gesetzt sind.

## 3. FPGA-Core flashen

> **Achtung:** Meldet `as-getid` die Zeile `Silicon-ID: 17 ** unknown **`, dann **kein** `.rbf` flashen. Zuerst die AVR-Firmware aktualisieren (Abschnitt 2).

### Variante A: über die FPGA-Shell (`.rbf`)

1. Die `.rbf`-Datei aus `Configware/` herunterladen und die md5-Summe mit der Tabelle in `Configware/README.md` vergleichen.
2. Die Datei auf die µSD-Karte (FAT16/32) kopieren und die Karte in den AVR-µSD-Slot (Lötseite) stecken.
3. Das Board einschalten und das Terminal an **AVR-Debug** anschließen.
4. In der Shell:
   ```
   ls                                    # Karte ok, Datei vorhanden?
   as-getid                              # Config-Flash erkannt?
   as-write SUSKA_IV_B_FALCON_260409.rbf # Core in den Config-Flash schreiben
   reset                                 # Board ausschalten
   #                                     # Board einschalten
   ```
5. Nach dem Neustart zeigt `FPGA-Version` die neue Core-Version an.

### Variante B: mit USB-Blaster und Quartus

| Datei | Anschluss | Quartus-Modus | Wirkung |
|---|---|---|---|
| `.pof` | **Active Serial** | Active Serial Programming | dauerhaft im Config-Flash |
| `.sof` | **JTAG** | JTAG | direkt ins FPGA, nur bis zum nächsten Ausschalten |

So geht es im Quartus-Programmer (Menü Tools → Programmer):

1. Als Hardware den USB-Blaster wählen.
2. Den passenden Modus einstellen (Active Serial oder JTAG).
3. Die Datei auswählen.
4. Den Haken bei **Program/Configure** setzen.
5. Start drücken.

Mit `.sof` kann man einen neuen Core gefahrlos testen. Er übersteht auch Resets, ist aber nach dem Ausschalten wieder weg.

### Änderungen ab Core 260409

- Gebootet wird jetzt von **SCSI** wie bei einem echten Falcon, nicht mehr von ACSI. Man braucht also ein TOS oder EmuTOS, das von SCSI bootet.
- Im Flash können jetzt 16 ROM-Cartridges liegen.
- TOS- und Cartridge-Flash lassen sich in 512-KB-Segmenten löschen.

## 4. TOS flashen

### Einzelnen Slot tauschen (ab Core 20260409 mit aktueller AVR-Firmware)

Ein einzelnes 512-KB-TOS lässt sich austauschen, ohne den ganzen Flash zu löschen:

```
f-erase <slot>
f-write <slot> tosfile.img
```

`<slot>` ist eine Zahl von 0 bis 15.

### Ganze TOS-Kollektion schreiben

Eine Kollektion ist ein 8-MB-Image mit 16 Slots à 512 KB.

1. Die Kollektion (z. B. `r-b4dbg.img` aus `Tos/`) auf die µSD-Karte kopieren und die Karte in den AVR-µSD-Slot (Lötseite) stecken.
2. Das Board einschalten und die Shell öffnen.
3. Diese Befehle eingeben:
   ```
   ls                    # Datei vorhanden?
   f-erase all           # ganzen TOS-Flash löschen
   ```
4. Warten, bis die **rote LED** aufhört zu blinken.
5. Die Kollektion schreiben:
   ```
   f-write 0 r-b4dbg.img # Kollektion schreiben, danach bootet das Board
   ```

Eine eigene Kollektion baut man, indem man 16 Images à 512 KB aneinanderhängt. Ausführlich mit Auffüllen und Prüfen steht das unter [TOS-Images erstellen](?p=Dokumentation/tos_images):

```
cat leer512k.img leer512k.img tos162de.img tos162uk.img tos206de.img tos206uk.img \
    tos306bf.img tos404bf.img etos140.img tos404bf-68k30l.img leer512k.img \
    leer512k.img leer512k.img etoscurr.img etosdebug.img etoscli.img > r-b4.img
```

### Belegung `r-b4dbg.img`

Bei den Schaltern 3–6 bedeutet obere Stellung = 1, untere Stellung = 0.

| Schalter 3–6 | TOS |
|---|---|
| 0000 | EmuTOS |
| 1111 | EmuTOS, nur CLI (auf HDMI und MFP-UART) |
| alle anderen | EmuTOS mit Debug-Ausgabe auf dem MFP-UART |

### Belegung `r-b4.img` (Standard-Kollektion)

| Schalter 3–6 | TOS | Offset |
|---|---|---|
| 0000, 0001 | leer | 0x000000, 0x080000 |
| 0010 / 0011 | tos162de / tos162uk | 0x100000 / 0x180000 |
| 0100 / 0101 | tos206de / tos206uk | 0x200000 / 0x280000 |
| 0110 | tos306bf | 0x300000 |
| 0111 | tos404bf (braucht MMU) | 0x380000 |
| 1000 | etos140 | 0x400000 |
| 1001 | tos404bf-68k30l (ohne MMU) | 0x480000 |
| 1010–1100 | leer | 0x500000–0x600000 |
| 1101 | etoscurr | 0x680000 |
| 1110 | etosdebug | 0x700000 |
| 1111 | etoscli | 0x780000 |

Die beiden TOS-4.04-Varianten sind für das Booten über ACSI gepatcht. Ab Core 260409 bootet das Board aber nur noch von SCSI.

## 5. TOS testen ohne Flashen (Shadow-TOS)

Ein TOS lässt sich auch ins RAM hinter dem ROM laden, ohne den Flash zu ändern. Es bleibt aktiv, bis man das Board ausschaltet.

- **Fertiges TOS laden:** Im Ordner `C:\SHADOW` ein `SH-*.PRG` starten, z. B. `SH-ET121.PRG`.
- **Eigenes Image testen:**
  1. Das 512-KB-Image als `C:\TESTTOS.IMG` speichern.
  2. `TESTTOS.PRG` starten.
- **Zurück zum geflashten TOS:** `COLDROM.PRG` starten oder das Board aus- und wieder einschalten.

## Config-Schalter (1–10)

| Schalter | Funktion |
|---|---|
| 1–2 | Monitor: `10` = VGA, `01` = RGB, `00` = Monochrom (SM124). Nur bei der IV-B mit VGA-Ausgang. Bei der IV-B mit HDMI/DVI-Ausgang sind die Schalter ab Core 2K26A ohne Funktion, der Core stellt dort fest VGA ein. |
| 3–6 | TOS-Slot binär, Schalter 3 = MSB, Schalter 6 = LSB |
| 7 | ON = 68K30-Caches aus |
| 8 | ON = 68K30-MMU aus |
| 9 | ON = 48 MB ALTRAM an |
| 10 | reserviert |

## Front-LEDs (ab Core 2K25B)

| LED | Bedeutung |
|---|---|
| Grün | blinkt beim Einlegen der SD-Karte (langsam = SDSC, mittel = SDHC, schnell = SDXC), danach Dauerlicht |
| Rot | SD-Zugriff. Blinkt sie im Wechsel mit Grün, liegt ein Zugriffsfehler vor. |
| Blau | Fehler im IP-Core (PLL) |
| Gelb | Betriebsanzeige |

Bei älteren Cores sind die Farben vertauscht: Blau ↔ Grün und Gelb ↔ Rot.

## Quellen

- [{SUSKA4}](https://github.com/{SUSKA4}): `Firmware/README.md`, `Configware/README.md`, `Configware/howto-rbf.txt`, `Tos/README.md`, `Documents/`
- Mails (2025)
