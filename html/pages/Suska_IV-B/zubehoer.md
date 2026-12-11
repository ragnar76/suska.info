Suska IV-B Zubehör
---
description: Extension-Board, PS/2-Option, Downloadadapter und WLAN-Modul für das Suska-IV-B
status: 200
order: 25
siehe: Suska_IV-B/anschluesse, Dokumentation/fpga-shell, Suska_IV-B/tipps
hinweis: Preise laut [Inventronik-Shop](https://shop.inventronik.de/), Stand Dezember 2026. Die Teile werden in Handarbeit gefertigt, die Lieferzeit liegt bei etwa drei Wochen.
---
Für die Suska-IV-B gibt es bei Inventronik vier Zubehörteile. Drei davon (PS/2-Option, Downloadadapter und WLAN) sind **Supporterprodukte**: Ihr Kauf unterstützt die Weiterentwicklung von Core und Hardware.

| Zubehör | Wofür | Anschluss auf dem Board | Preis |
|---|---|---|---|
| [Extension-Board](#extension-board) | MIDI, Drucker, Falcon-Gameports, zweiter Joystick | Extension | 166,00 € |
| [PS/2-Option](#ps-2-option) | PS/2-Tastatur und -Maus | PS/2 Option | 34,00 € |
| [Downloadadapter](#downloadadapter) | Verbindung zur FPGA-Shell vom PC aus | AVR-Debug | 34,00 € |
| [WLAN](#wlan) | WLAN über ein Raspberry Pi Pico W | Pico WIFI (Micro-USB) | 34,00 € |

## Extension-Board

Das [Extension-Board](https://shop.inventronik.de/de/startseite/38-suska-iv-b-extensionboard.html) rüstet Schnittstellen nach, die das kleine Gehäuse nicht hat:

* **MIDI**
* **Druckeranschluss** (IEEE 1284, parallel)
* die beiden **Falcon-Gameports** (Enhanced Joystick)
* einen **zweiten Joystick**
* einen Steckverbinder für kleinere eigene Erweiterungen

Das Board hängt über ein Datenkabel am internen Stecker **Extension** und bekommt darüber auch seinen Strom. Die Signale werden **seriell** zwischen Board und Suska übertragen. Deshalb sind die Datenraten geringer als bei echten parallelen Schnittstellen, für übliche Anwendungen reicht es aber.

> **Hinweis:** Laut Shop richtet sich das Board an versierte Anwender und Entwickler. Die passende FPGA-Konfiguration ist derzeit noch experimentell.

Im Lieferumfang sind das Board, das Anschlusskabel und eine Kurzanleitung.

## PS/2-Option

Die [PS/2-Option](https://shop.inventronik.de/de/startseite/39-suska-iv-ps2-option.html) ist ein kleines Modul mit Kabel für den internen Wannenstecker **PS/2 Option**. Damit lassen sich eine PS/2-Tastatur und eine PS/2-Maus anschließen. Die Geräte werden nach einem Kaltstart automatisch erkannt.

Praktisch ist das vor allem, wenn die USB-Treiber (noch) nicht laufen, siehe [Notfall: PS/2](?p=Suska_IV-B/tipps#notfall-ps-2). Eine PS/2-Maus oder -Tastatur funktioniert auch parallel zu USB.

> **Achtung:** Im Suska-Gehäuse ist laut Shop kein Platz für das Modul vorgesehen.

## Downloadadapter

Der [Downloadadapter](https://shop.inventronik.de/de/startseite/40-suska-iv-downloadadapter.html) ist ein USB-Seriell-Adapter mit FTDI-Chip und passendem Kabel für den Stecker **AVR-Debug**. Linux, Windows und macOS erkennen ihn ohne extra Treiber.

Über ihn spricht man mit der [FPGA-Shell](?p=Dokumentation/fpga-shell) auf dem System-Mikrocontroller, um z. B. TOS in den Flash zu schreiben, den FPGA-Core zu wechseln oder Systeminformationen auszulesen. Wie das geht, steht unter [Flashen](?p=Suska_IV-B/flashen).

Im Lieferumfang sind der Adapter, ein USB-Kabel und das Suska-Verbindungskabel. Wer schon einen USB-Seriell-Adapter hat, kann auch den nehmen und braucht nur ein passendes Kabel. Der Downloadadapter passt auch an das [III-B](?p=Suska_III-B/zubehoer) und [III-C](?p=Suska_III-C/zubehoer).

## WLAN

Das [WLAN-Modul](https://shop.inventronik.de/de/startseite/43-suska-iv-wlan.html) ist ein **Raspberry Pi Pico W**, der direkt auf den internen Micro-USB-Anschluss **Pico WIFI** gesteckt wird. Damit kommt die Suska ins WLAN. Die Front- und Rückblende des Gehäuses sind aus Kunststoff, damit das Funksignal durchkommt.

Auf dem Pico W läuft das [picoWifi von C. Zietz](https://github.com/czietz/picowifi). Die Einrichtung ist einfach, und wer sich das nicht zutraut, kann sie laut Shop kostenlos von Inventronik erledigen lassen. Wie man danach unter TOS ins Netz kommt und Dateien überträgt, steht unter [WLAN mit picoWifi](?p=Suska_IV-B/tipps#wlan-mit-picowifi).

Im Lieferumfang sind der Pico W, Befestigungsdübel und eine Kurzanleitung.

> **Tipp:** Wer das Modul selbst baut, nimmt einen Pico W **ohne** eingelötete Stiftleisten, sonst passt er nicht flach auf den Anschluss.

## Quellen

* [shop.inventronik.de](https://shop.inventronik.de/), Produktseiten (Stand Dezember 2026)
* [umatthe/suska4](https://github.com/umatthe/suska4): `Documents/000_a_leaflet.md`, `015_howto-wifi.md`, `016_keyboards_and_mice.md`
