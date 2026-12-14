Suska IV-B Übersicht
---
description: Die Suska IV-B in der Übersicht
status: 200
order: 1
---
<img class="img-fluid mx-auto d-block mb-3" src="assets/images/suska4b.jpg" alt="Die Suska IV-B">

Die **Suska-IV-B** ist ein Atari-Falcon-kompatibler Rechner auf FPGA-Basis. Sie wurde im August 2025 von Wolfgang Förster (Inventronik) vorgestellt, Firmware und viele Tools kommen aus der Community. In einem kleinen Gehäuse stecken ein großes Cyclone-10-FPGA, ein 68030, 14 MB ST-RAM und 48 MB ALTRAM, USB und optional WLAN.

## Auf einen Blick

* **Falcon-Core** mit 68030, Blitter und Videl, ab Werk mit EmuTOS
* **64 MB SDRAM:** 14 MB ST-RAM und 48 MB ALTRAM
* **USB** für Tastatur, Maus, Sticks (Lightning-kompatibel), **WLAN** über ein internes picoWifi
* **SD-Karte** als Festplatte, ein fertiges Image mit Treibern liegt bei
* **16 TOS-Slots** im Flash, umschaltbar per DIP-Schalter
* Versorgung über **USB-C** (5 V)

## Erste Schritte

1. USB-Tastatur und -Maus hinten anstecken, Monitor an DVI anschließen.
2. Ein USB-Netzteil mit mindestens 1,5 A anschließen.
3. Die rechte Taste etwa 2 Sekunden drücken: Die Suska schaltet ein und bootet EmuTOS von der SD-Karte.
4. Knopfzelle (Renata/Varta 364) prüfen, sonst stimmt die Uhrzeit nicht.

Wer WLAN möchte, steckt ein picoWifi auf den internen Micro-USB-Anschluss und startet `C:\UIPWIFI.TOS`. Die Anleitung dazu steht unter [WLAN und Internet](?p=Suska_IV-B/wlan).

## Alle Seiten zur IV-B

| Seite | Inhalt |
|---|---|
| [Hardware](?p=Suska_IV-B/hardware) | FPGA, Speicher, USB, Core-Versionen, Zubehör |
| [Anschlüsse](?p=Suska_IV-B/anschluesse) | Stecker außen und innen, Tasten, LEDs, Config-Schalter |
| [Zubehör](?p=Suska_IV-B/zubehoer) | Extension-Board, PS/2-Option, Downloadadapter, WLAN |
| [Flashen](?p=Suska_IV-B/flashen) | AVR-Firmware, FPGA-Core und TOS einspielen |
| [WLAN und Internet](?p=Suska_IV-B/wlan) | picoWifi einrichten, Dateien übertragen, mit STinG oder FreeMiNT ins Internet |
| [Tipps](?p=Suska_IV-B/tipps) | USB, WLAN, EmuTOS, FreeMiNT und bekannte Probleme |

Außerdem gibt es einen [Blogeintrag zur neuen Suska](?p=blog/003_neue_suska).

## Ausblick

Laut den [Releasenotes 2K26A](http://download.experiment-s.de/Configware/2K26A/Releasenotes-2K26A.txt) kommt als Nächstes vermutlich der „Suska-IV-B-Sequencer“. Außerdem ist eine **Suska-IV-C** angekündigt. Für sie ist im Falcon-Core schon eine IDE-Schnittstelle vorbereitet.

## Links

* Doku, Firmware, Cores und HD-Images: [{SUSKA4} auf GitHub](https://github.com/{SUSKA4})
* Downloads: [experiment-s.de](http://www.experiment-s.de/en/download/)
* Zubehör (Extension-Board, PS/2-Option, Downloadadapter, WLAN): [shop.inventronik.de](https://shop.inventronik.de/), Übersicht unter [Zubehör](?p=Suska_IV-B/zubehoer)
