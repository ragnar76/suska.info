Allgemeine Tipps
---
description: Tipps für alle Suska-Boards: HD-Images, Shadow-TOS und Flashen
status: 200
order: 40
os: linux
---
Diese Tipps gelten für alle Suskas. Board-spezifische Tipps stehen unter [III-C](?p=Suska_III-C/tipps), [III-B](?p=Suska_III-B/tipps) und [IV-B](?p=Suska_IV-B/tipps).

## HD-Images

* **Ein Image für alle:** In Hatari erstellte Images (z. B. 480 MB) funktionieren auf Suska-C, B und MiST(er). Die [FPGA-Shell](?p=Dokumentation/fpga-shell#fehlermeldungen-beim-start) kann so ein Image allerdings nicht lesen. Wo sie die Karte mitbenutzt, braucht sie eine eigene, normal formatierte Karte (IV-B: im AVR-Slot).
* **Neues Image anlegen** (Linux):
  ```
  dd if=/dev/zero of=hdimage.img bs=1K count=500K
  ```
  Die Datei in Hatari als Festplatte einbinden, mit HDDRIVER (oder einem anderen Treiber) partitionieren und befüllen.
* **Partitionieren:** TOS- und Windows-kompatibel anlegen und HDDRIVER installieren. Dann bootet TOS über HDDRIVER und EmuTOS ebenfalls, weil es den Bootsektor ignoriert. 32-GB-Karten wurden schon genutzt.
* **Auf SD-Karte schreiben:**
  ```
  dd if=hdimage.img of=/dev/sdX
  ```
* **Auf CF-Karte für IDE** (Suska-III-C) mit Byte-Tausch:
  ```
  dd if=hdimage.img of=/dev/sdX conv=swab
  ```
  Eine CF vom Suska-C auf SD umziehen: erst von der CF mit `conv=swab` lesen, dann ohne auf die SD schreiben.
* Beim B-Board die **letzten 16 MB der Karte freilassen**, siehe [III-B Tipps](?p=Suska_III-B/tipps).

<div class="alert alert-danger" role="alert">
Bei <code>dd</code> immer doppelt prüfen, welches Gerät die SD-Karte ist (<code>lsblk</code>). Ein falsches <code>of=</code> überschreibt die eigene Festplatte!
</div>

**Bomben?** Kommen sie **nach** dem Laden von HDDRIVER, liegt es eher an der CPU- oder ALTRAM-Einstellung. Kommen sie **davor**, wurde beim CF-Image vielleicht `conv=swab` vergessen.

## Shadow-TOS: TOS ausprobieren ohne zu flashen

Aktuelle Cores können ein TOS von der Festplatte resetfest ins RAM hinter dem ROM laden und das ROM ausblenden. Das TOS bleibt aktiv, bis man den Strom abschaltet. Der Flash bleibt unverändert.

1. Die Ordner `SHADOW`, `CART` und `TOS` vom Suska-HD-Image nach `C:\` kopieren.
2. Ein `SH-*.PRG` aus `C:\SHADOW` starten, z. B. `SH-ETCUR.PRG` für ein aktuelles EmuTOS.
3. Zurück zum geflashten TOS geht es mit `COLDROM.PRG` oder durch Aus- und Einschalten.

* Mit `TESTTOS.PRG` testet man ein eigenes Image `C:\TESTTOS.IMG` (512 KB).
* Das funktioniert für TOS-Versionen bei 0xE00000 (TOS 1.62, 2.0x, EmuTOS). Für TOS 1.x bei 0xFC0000 gab es 2023 noch kein fertiges Programm.
* Auch ROM-Module lassen sich so laden, z. B. die Diagnose-Cartridge. `SH-SCART.PRG` blendet ein Modul mit Tools als Laufwerk ein.

## Flashen

* **Kaputtflashen** kann man eine Suska kaum: Solange die FPGA-Shell läuft, kann man immer einen neuen Core schreiben. Im schlimmsten Fall spielt man mit dem USB-Blaster ein funktionierendes Image ein.
* **Erst testen, dann flashen:** Ein `.sof` über JTAG lädt einen Core nur bis zum Ausschalten ins FPGA, der Config-Flash bleibt unberührt.
* **Startet ein Core nicht richtig**, das Board ganz vom Strom trennen und eine Minute warten.
* Flashen über die Shell dauert etwas: Die SD-Karte hängt an Software-SPI. Ein Flash-Programm auf Atari-Seite gibt es nicht.

Anleitungen: [AVR flashen](?p=Dokumentation/avr_flashen), [FPGA-Shell](?p=Dokumentation/fpga-shell), [Quartus](?p=Dokumentation/quartus_flashen).

## Downloads und Quellen

* Wolfgangs Cores, Sourcen und Releasenotes: [experiment-s.de](http://www.experiment-s.de/en/download/)
* Firmware, Cores, TOS-Images und Doku der IV-B: [umatthe/suska4](https://github.com/umatthe/suska4), Firmware aller Boards: [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware)
* Das Suska-III-C ist komplett Open Source. Beim B und BF fehlen die Sourcen der Gigafile.

<div class="alert alert-secondary" role="alert">
Die Suskas sind Bastlerboards. Wer einfach einen möglichst kompletten Atari möchte, ist mit MiST(er) oder Apollo besser bedient. Wer gerne selbst Hand anlegt, hat an einer Suska viel Spaß.
</div>
