Suska IV-B WLAN und Internet
---
description: Schritt für Schritt: das picoWifi in der Suska-IV-B einrichten, Dateien per WLAN übertragen und mit STinG oder FreeMiNT ins Internet gehen
status: 200
order: 35
siehe: Suska_IV-B/zubehoer, Suska_IV-B/tipps, Suska_IV-B/anschluesse
hinweis: Die Dateiübertragung mit dem uIP-Tool ist auf der Suska-IV-B erprobt. STinG und FreeMiNT sollten laut den Howtos genauso laufen wie mit jedem anderen Lightning-USB, ausprobiert haben wir das auf der Suska noch nicht.
---
Die Suska-IV-B kommt mit einem **picoWifi** ins WLAN. Das ist ein Raspberry Pi Pico W mit der Firmware [picoWifi von C. Zietz](https://github.com/czietz/picowifi), gesteckt auf den internen Micro-USB-Anschluss **Pico WIFI**. Für den Atari ist es ein USB-Netzwerkgerät. Damit gibt es drei Wege ins Netz:

| Weg | Wofür | Was man braucht |
|---|---|---|
| [uIP-Tool](#4-dateien-uebertragen-mit-dem-uip-tool) | Dateien zwischen PC und Suska austauschen | nur `C:\UIPWIFI.TOS`, liegt auf der SD-Karte |
| [STinG](#5-ins-internet-mit-sting) | Internet unter TOS: FTP, Web, Mail | STinG und den Treiber `USB_NET.STX` |
| [FreeMiNT](#6-ins-internet-mit-freemint) | Internet unter MiNT | FreeMiNT mit USB-Stack und `picowifi.xif` |

## 1. Das Modul

* Das fertige [WLAN-Modul bei Inventronik](?p=Suska_IV-B/zubehoer#wlan) ist ein Pico W. Auf Wunsch spielt Inventronik die Firmware auch gleich auf, dann kann man Schritt 2 überspringen.
* Wer selbst baut: einen **Raspberry Pi Pico W** kaufen, und zwar **ohne** eingelötete Stiftleisten, sonst liegt er nicht flach auf dem Anschluss. Ein Pico ohne „W“ hat kein WLAN und geht nicht. Auf der Suska bestätigt ist der Pico W, der neuere Pico 2 W ist dort noch nicht ausprobiert.

## 2. Firmware aufspielen

Das geht an einem beliebigen PC, nicht an der Suska:

1. Die Firmware `picowifi-pico_w.uf2` von der [Release-Seite des picoWifi](https://github.com/czietz/picowifi/releases/tag/latest) herunterladen (für einen Pico 2 W: `picowifi-pico2_w.uf2`).
2. Die Taste **BOOTSEL** auf dem Pico gedrückt halten und ihn per USB-Kabel an den PC anschließen. Er erscheint als Laufwerk, wie ein USB-Stick.
3. Die `.uf2`-Datei auf dieses Laufwerk kopieren. Der Pico startet von selbst neu und meldet sich danach als USB-Gerät *PicoWifi*.

Ein Update geht genauso.

## 3. WLAN-Zugangsdaten hinterlegen

Es gibt zwei Möglichkeiten. Wir empfehlen die erste.

**Auf dem picoWifi speichern (empfohlen):**

1. Das Python-Skript `wificred-store.py` aus dem [picoWifi-Repository](https://github.com/czietz/picowifi) (auch als `wificred-store.zip` auf der Release-Seite) am PC starten. Es fragt nach WLAN-Name und Passwort und schreibt eine Datei `wificred.uf2`.
2. `wificred.uf2` wie die Firmware aufspielen: BOOTSEL halten, anschließen, Datei kopieren.

Die Zugangsdaten bleiben auch bei einem Firmware-Update erhalten. Löschen lassen sie sich mit `wificred-delete.uf2`.

**Auf der Suska speichern:** eine Textdatei `C:\WIFICRED.CFG` anlegen. In die erste Zeile kommt der WLAN-Name (SSID), in die zweite das Passwort, sonst nichts, auch keine Leerzeilen. Das picoWifi kann WPA und WPA2.

Danach den Pico flach auf den Anschluss **Pico WIFI** stecken und mit den beiliegenden Dübeln befestigen (wo der Anschluss sitzt, steht unter [Anschlüsse](?p=Suska_IV-B/anschluesse)).

## 4. Dateien übertragen mit dem uIP-Tool

Die USB-Treiber sind auf der mitgelieferten SD-Karte schon eingerichtet. Es sind angepasste Lightning-Treiber, die alle vier Ports des USB-Chips kennen, auch den internen für das picoWifi (siehe [Tipps](?p=Suska_IV-B/tipps)).

1. Die Suska starten und `C:\UIPWIFI.TOS` aufrufen.
2. Warten, bis die grüne LED am picoWifi leuchtet. Dann ist es im WLAN, und das Programm zeigt die IP-Adresse der Suska an, sofern der Router Adressen automatisch vergibt.
3. Am PC im Browser `http://<IP-der-Suska>` öffnen. Oder mit einem FTP-Programm verbinden, unter Linux zum Beispiel `pftp <IP-der-Suska>`, Benutzer und Passwort leer lassen, dann `cd c`, `bin`, `put DATEI`.
4. Beenden mit Leertaste oder Esc, **nicht** mit Ctrl+C, das bringt die USB-Treiber durcheinander.

Klappt es nicht:

* `F2` im uIP-Tool zeigt den Status. Wichtig ist die Zeile *Wifi status*. Wechselt sie bei mehrmaligem `F2` zwischen *Connected* und *Authentication failed*, ist das Passwort falsch.
* Unter `F2` steht auch die Signalstärke (RSSI): −40 bis −50 dB ist sehr gut, −60 dB in Ordnung, −80 dB grenzwertig.
* Eine fehlerhafte `C:\UIP.CFG` kann stören. Wer die Zugangsdaten auf dem picoWifi gespeichert hat, braucht sie nicht und kann sie löschen.
* Ob das picoWifi als USB-Gerät erkannt wird, zeigt das USB-Utility (`USBTOOL.ACC`, im Desktop unter dem Atari-Menü).

## 5. Ins Internet mit STinG

STinG ist ein Netzwerk-Stack für TOS. Damit laufen zum Beispiel das FTP-Programm [Litchi](https://ptonthat.fr/litchi/) und der Webbrowser CAB.

1. STinG installieren, wie in seiner Anleitung beschrieben.
2. Den STinG-Treiber für das picoWifi, `USB_NET.STX` aus [czietz/usbsting](https://github.com/czietz/usbsting), in den Ordner `STING` kopieren.
3. Im `AUTO`-Ordner muss `STING.PRG` **nach** den USB-Treibern geladen werden.
4. Im CPX *STinG Port Setup* die Schnittstelle **USBether** auswählen und aktivieren. Ihr eine feste IP-Adresse aus dem Heimnetz und die Netzmaske geben, zum Beispiel `192.168.178.50` und `255.255.255.0`. STinG kann sich keine Adresse automatisch vom Router holen.
5. Im CPX *STinG Protocols* unter *Resolver* einen DNS-Server eintragen, meist die Adresse des Routers.
6. In `STING\ROUTE.TAB` den Weg ins Heimnetz und den Router als Gateway eintragen. Die Spalten sind Netz, Netzmaske, Schnittstelle und Gateway, getrennt durch Tabulatoren. Mit einem Router unter `192.168.178.1`:

   ```
   192.168.178.0	255.255.255.0	USBether	0.0.0.0
   0.0.0.0	0.0.0.0	USBether	192.168.178.1
   ```

7. Für mehr Tempo im CPX *STinG Internals* den Wert *Delay* auf 10 senken.
8. Den TCP-Treiber `TCP.STX` durch die [korrigierte Fassung](https://www.chzsoft.de/storage/TCP.STX) ersetzen, sonst klappt die Verbindung zu manchen Servern nicht.

Die meisten Webseiten sind heute nur noch verschlüsselt (HTTPS) erreichbar. Damit tun sich die alten Atari-Browser schwer, FTP und einfache Seiten gehen besser.

## 6. Ins Internet mit FreeMiNT

Für FreeMiNT die **MMU abschalten** (Config-Schalter 8 auf On), siehe [Tipps](?p=Suska_IV-B/tipps#freemint).

1. Den USB-Stack von MiNT laden (`usb.km`, den Treiber für den USB-Chip und `eth.udd`, alles über `loader.prg`). Für die Suska die angepassten Treiber aus [umatthe/freemint (Branch USB1164)](https://github.com/umatthe/freemint/tree/USB1164) nehmen, die normalen Lightning-Treiber kennen den internen Port nicht.
2. `picowifi.xif` aus den [FreeMiNT-Snapshots](https://freemint.github.io/#snapshots) zu den anderen `.xif`-Dateien der MiNT-Installation kopieren. Die Schnittstelle heißt dann `pwi0`.
3. Adresse und Gateway setzen, zum Beispiel:

   ```
   ifconfig pwi0 addr 192.168.178.50 up
   route add default pwi0 gw 192.168.178.1
   ```

   Beide Zeilen können in die `mint.cnf`, **hinter** die Zeile mit `loader.prg`.
4. In `/etc/resolv.conf` (auf FAT: `resolv.con`) den DNS-Server eintragen: `nameserver 192.168.178.1`.

Auch hier leuchtet die LED am picoWifi, sobald es im WLAN ist. Zugangsdaten sucht der MiNT-Treiber zusätzlich in `/etc/wificred.cfg`.

## Quellen

* [czietz/picowifi](https://github.com/czietz/picowifi): `README.md` (Firmware, Zugangsdaten, uIP-Tool, STinG, MiNTNet)
* [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/015_howto-wifi.md`, `014_howto-usb-subsystem.md`
* Mails aus dem Jahr 2025 zur Inbetriebnahme des picoWifi an der IV-B
