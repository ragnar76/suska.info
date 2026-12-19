Suska IV-B Tipps
---
description: Tipps, Tricks und bekannte Probleme beim Suska-IV-B
status: 200
order: 40
---
Die Tipps stammen aus Mails (2025) und dem Repository [{SUSKA4}](https://github.com/{SUSKA4}).

## Erste Schritte

* Die IV-B ist ein **Falcon** mit 14 MB RAM und 48 MB ALTRAM, USB (Maus, Tastatur, Sticks), WLAN über picoWifi und digitalem Video.
* Ab Werk sind ein aktueller Falcon-Core und EmuTOS installiert. Die mitgelieferte SD-Karte bootet mit EmuTOS und mit TOS (Demo von HDDRIVER) und hat die USB-Treiber schon eingerichtet.
* Einen öffentlichen STE-Core gibt es nur rudimentär. TOS 1.x und 2.x sind deshalb derzeit nicht sinnvoll.
* **Knopfzelle einsetzen** (Renata/Varta 364), sonst stimmen Datum und Uhrzeit nicht.
* Netzteil: USB-C mit 5 V, mindestens 1,5 A empfohlen.

## USB

* Der USB-Chip hat 4 Ports, drei sind herausgeführt (zwei hinten, einer innen für das picoWifi). Die originalen Lightning-Treiber kennen nur zwei Ports. Die angepassten Treiber liegen unter [umatthe/freemint (Branch USB1164)](https://github.com/umatthe/freemint/tree/USB1164) und sind auf der mitgelieferten SD-Karte schon installiert.
* Mehrere Mäuse oder Tastaturen gleichzeitig verträgt der Lightning-Stack nicht. Eine PS/2-Maus oder -Tastatur parallel zu USB geht.

### Wenn ein USB-Gerät zickt

1. Erst ohne externe Geräte booten. Root-Hub und picoWifi sollten erscheinen.
2. Dann die Geräte einzeln dazustecken, jeweils einmal am rechten und am linken Port.
3. Nach einem „bösen“ Gerät neu booten.
4. Die kleinen grünen LEDs neben den USB-Buchsen sollten gleichmäßig leuchten. Flackert eine, liefert der Port wahrscheinlich zu wenig Strom.
5. `info` in der [FPGA-Shell](?p=Dokumentation/fpga-shell) zeigt die Eingangsspannung.

* Die Debug-Profile `blitz-debug` und `usbdriver-debug` im HD-Image (XBoot) machen USB sehr wackelig. Im Normalbetrieb nicht verwenden.
* Seit dem Core vom 11.10.2025 werden Maus/Tastatur-Kombigeräte besser erkannt.
* USB-Stick testen: `C:\SUSKA\TESTS\TST_FSYS.TOS` schreibt `FSYS_206.TXT` nach C:. Ein paar Fehler bei negativen Sonderfällen sind normal.

### Notfall: PS/2

Auf dem Board gibt es den Wannenstecker **PS/2 Option**. Mit der PS/2-Option (Zubehör) oder einem selbst gebauten Adapter kann man das Board auch ohne funktionierende USB-Treiber bedienen.

## WLAN mit picoWifi

Die ausführliche Anleitung, vom Aufspielen der Firmware bis ins Internet mit STinG oder FreeMiNT, steht unter [WLAN und Internet](?p=Suska_IV-B/wlan). Hier nur das Wichtigste:

* Verwendet wird das normale [picoWifi von C. Zietz](https://github.com/czietz/picowifi), nicht das picoWifi 2 (ungetestet). Es steckt flach auf dem internen Micro-USB-Anschluss, deshalb **keine Stiftleisten** in die IOs einlöten.
* Die WLAN-Zugangsdaten am besten auf dem picoWifi speichern, dann braucht man keine `UIP.CFG`. Bei Problemen eine fehlerhafte `UIP.CFG` löschen.
* `C:\UIPWIFI.TOS` meldet die IP-Adresse. `F2` zeigt Link- und WLAN-Status. Die grüne LED am picoWifi leuchtet, sobald es im WLAN ist.

### Dateien per WLAN übertragen

Mit laufendem `UIPWIFI.TOS`:

* im Browser `http://<IP-der-Suska>` öffnen, oder
* unter Linux mit `pftp <IP-der-Suska>`, Benutzer und Passwort leer lassen, dann `cd c`, `bin`, `put DATEI`.

## TOS ausprobieren

* `TESTTOS.PRG`: ein 512-KB-TOS als `C:\TESTTOS.IMG` ablegen und das Programm starten. Das TOS bleibt bis zum Ausschalten aktiv, der Flash bleibt unverändert.
* Mehr dazu unter [Shadow-TOS](?p=Dokumentation/allgemeine_tipps).

## EmuTOS und TOS 4

* Baut sich der Bildschirm mit dem EmuTOS von der EmuTOS-Webseite langsam auf, das angepasste `etoscurr.img` nehmen. Es nutzt den Blitter auch mit ALTRAM. Wo es liegt und wie man es selbst baut, steht unter [EmuTOS für die IV-B](?p=Dokumentation/tos_images#emutos-fuer-die-iv-b).
* In der Kollektion `r-b4dbg.img` gilt: Schalterstellung 0000 = normales EmuTOS, 1111 = EmuTOS mit Kommandozeile, alle anderen = Debug-EmuTOS.
* Für TOS 4.04 gibt es einen Patch ([TOSPATCH](https://www.markusheiden.de/atari/tospatch.html) von Markus Heiden, `TOSPATCH.TTP` mit `404_BF.FIL`) auf der SD-Karte, siehe auch [TOS-Images erstellen](?p=Dokumentation/tos_images). Seit Core 20260409 bootet der Core von **SCSI** statt ACSI. Ältere Anleitungen, die vom ACSI-Boot sprechen, sind damit überholt.

## FreeMiNT

* Die **MMU abschalten** (Config-Schalter 8 auf On), sonst gibt es Illegal-Instruction-Fehler. Bewährt hat sich `mint000`.
* Wer die `.prg`-Treiber startet, nutzt die TOS-Treiber von Lightning, nicht die MiNT-Treiber. Anleitung: [Lightning ST im newtosworld-Wiki](https://wiki.newtosworld.de/index.php?title=Lightning_ST).

## Bekannte Probleme

Laut den [Releasenotes 2K26A](http://download.experiment-s.de/Configware/2K26A/Releasenotes-2K26A.txt):

* Die STE-Cores laufen an HDMI womöglich nicht richtig, weil HDMI eine Mindestauflösung verlangt.
* Die AVR-Firmware lässt sich nur ohne Karte im AVR-µSD-Slot flashen, siehe [Flashen](?p=Suska_IV-B/flashen).
* Mit EmuTOS und eingeschaltetem Blitter froren mit PS/2-Geräten die Menüs ein. Seit Core 2K26A ist das behoben, USB-Geräte waren nie betroffen.
* Behoben in neueren Cores: Ein Adressierungsfehler im 68K30 (seitdem läuft **HDDRIVER V13**) und Fehler im SCSI-Controller 5380, sodass die Gigafile über SCSI funktioniert.

Probleme mit TOS und Programmen, die alle Suskas betreffen, stehen unter [Allgemeine Tipps](?p=Dokumentation/allgemeine_tipps#bekannte-probleme).

## Serielle Schnittstellen

* UART_MFP und UART_SCC laufen mit 38400 Baud. Am MFP-UART erscheinen je nach (Emu)TOS Debug-Ausgaben. Mit dem Kommandozeilen-EmuTOS läuft dort EmuCON. Dafür im Terminal Local Echo besser ausschalten.

Siehe auch die [allgemeinen Tipps für alle Suskas](?p=Dokumentation/allgemeine_tipps).
