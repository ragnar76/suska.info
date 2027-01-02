# TODO: Offene Fragen zur Webseite

Punkte, die noch geklärt werden müssen. Sie stehen bewusst nicht auf der Webseite.
Ist ein Punkt geklärt, die passende Seite unter `html/pages/` ergänzen und den Punkt hier abhaken.

## Noch zu klären

- [x] **III-B: Beschriftung des ISP-Steckers des System-Controllers.** Geklärt 12/2026: **ISP_SYSCTRL**. Das III-B hat außerdem JTAG, Active Serial und einen 3-poligen UART-Debug-Header, dessen Beschriftung von einem Bauteil verdeckt ist. Steht jetzt auf `Suska_III-B/anschluesse.md` und `Suska_III-B/flashen.md`.
- [x] **IV-B: Ein oder zwei µSD-Slots?** Geklärt 12/2026: zwei Slots, „SD-Card“ (Oberseite, normal große SD) für die Atari-Festplatte und der unbeschriftete AVR-µSD-Slot (Lötseite, microSD) für die FPGA-Shell. Deshalb zeigt der Bestückungsplan der Oberseite nur einen Slot. Steht jetzt auf `Suska_IV-B/anschluesse.md`.
  In Mails ist von zwei µSD-Slots die Rede, der untere davon für den AVR. Der Bestückungsplan *2025.2* zeigt nur einen Slot „SD-Card“.
  Vermutlich unterscheiden sich die Board-Revisionen.
  Betrifft: `Suska_IV-B/tipps.md` (stand dort bis 12/2026 als „Offene Frage“), `Suska_IV-B/anschluesse.md`
- [x] **III-B: Ein SD-Slot für beides?** Geklärt 12/2026: Das III-B hat nur einen SD-Slot (normale Größe), für FPGA-Shell und Atari-Festplatte zugleich. Zum Vergleich: III-C hat eine SD-Karte für die Shell und eine CF-Karte als Festplatte, IV-B eine microSD für die Shell und eine normale SD als Festplatte. „Unterer Slot“ ist von den III-B-Seiten entfernt.
- [x] **IV-B: Sind die Config-Schalter von außen erreichbar?** Geklärt 12/2026: ja, durch die Öffnung „sys config“. Steht so auf `Suska_IV-B/anschluesse.md`.

## Widersprüche in den Quellen

Diese stehen auf der Webseite als Warnung für die Leser („im Zweifel ausprobieren“). Sobald geklärt, die Warnung durch die richtige Angabe ersetzen.

- [ ] **IV-B picoWifi 2:** ungetestet, nur das normale picoWifi ist bestätigt.
  Betrifft: `Suska_IV-B/tipps.md`, `Suska_IV-B/zubehoer.md`
- [ ] **IV-B Extension-Board-Sequencer:** Laut Kopf des IV-B-Cores seit 2K25B eingebaut, laut Releasenotes 2K26A erst „the next upcoming feature“.
  Betrifft: `Suska_IV-B/uebersicht.md` (Ausblick)

## Am Board ausprobieren

- [ ] **IV-B WLAN mit STinG:** `USB_NET.STX`, USBether, `ROUTE.TAB` wie auf der Seite beschrieben. Laut `015_howto-wifi.md` sollte es wie mit jedem Lightning-USB laufen, getestet ist auf der Suska bisher nur das uIP-Tool.
  Betrifft: `Suska_IV-B/wlan.md` (Hinweis oben auf der Seite)
- [ ] **IV-B WLAN mit FreeMiNT:** `picowifi.xif`, `pwi0`, mit den USB1164-Treibern. Im Howto steht dazu noch „to be done“.
  Betrifft: `Suska_IV-B/wlan.md`

## Zurückgestellt: braucht einen VGA-Monitor oder HDMI-Upscaler

Diese Punkte lassen sich erst am Board prüfen, wenn ein passender Monitor da ist.

- [ ] **III-C Config-Schalter 3** (68K10-Core): Core-Listing „On = 68K00, Off = 68K10“, eine Mail sagt „Off = 68000“.
  Betrifft: `Suska_III-C/tipps.md`
  Hinweis: Mail vom 30.12.2021 (STE-68K10-Core) bestätigt „On = 68K00, Off = 68K10“, eine Mail vom 22.12.2021 nennt Schalter 3 „reserved“ (anderer Core).
- [ ] **III-B ALTRAM-Slots:** Doku „über `1000`“, Quellcode „über `0101`“, eine Mail „über `1010`“.
  Betrifft: `Suska_III-B/tipps.md`
- [ ] **III-B „Das Ausgabe-Gerät empfängt keine Daten“:** Hilft ein Core ohne Floppy wirklich? Bisher nur Vermutung.
  Betrifft: `Suska_III-B/tipps.md`
- [ ] **TOS 1.x mit 68K10-Core:** Releasenotes 2K26A: „TOS 1.00–1.06 booten nicht mit 68K10/68K30L/68K30“. Die Seiten zum III-B und III-C sagen, beim 68K10-Core laufe ein TOS bei 0xFC0000 im 68000-Modus.
  Betrifft: `Dokumentation/allgemeine_tipps.md` (Bekannte Probleme), `Suska_III-C/tipps.md`, `Suska_III-B/tipps.md`
- [ ] **III-B Schalter 1–2:** Laut Mails geklärt: Ende 2021 wurden die Config-Schalter neu sortiert (Mails „Neue Cores“, Dez. 2021), die aktuelle Belegung des B-Boards steht in einer Mail vom August 2024, die Readme der Daten-CD (2020) zeigt die alte. Steht so auf `Suska_III-B/flashen.md` und `anschluesse.md`. Noch am Board bestätigen.

## Fehler in den Upstream-Howtos (umatthe/suska4)

- [ ] `Documents/013_howto-sd-cards.md`: TOS 4 bootet angeblich über ACSI, seit Core 260409 nur noch über SCSI.
- [ ] `Documents/007_tos_suska-iv-b.md`: Endadressen der letzten Cartridge-Bereiche falsch (z. B. „0x740000 to 0x64ffff“).

## Webseitenoptimierung
- [x] `Apple Touchicons fehlen, in den logs stehen dazu 404 fehler'
- [x] `Hauptseite umsortiert. board-grid unter den Abschnitt Was sind Suskas gesetzt`
- [x] `Leadin neu geschrieben`
- [x] `description meta tag in folgendes ändern:

```
<meta name="description"
content="Private Dokumentationsseite zu den Atari-kompatiblen
Suska-Computern. Anleitungen, Hardwareinformationen und
Erfahrungsberichte. Das originale Suska-Projekt stammt von
Wolfgang Förster (experiment-S).">
```

- [x] `Ziel soll sein eine unabhängige Suska-Dokumentation positionieren und experiment-S als ursprüngliche Entwicklungsquelle klar herausstellen.`
- [x] `tag pillen unter dem Headerbild im blog entfernen`
- [x] `ein Klick auf das Headerbild soll nach / verlinken`

## Kuriositäten
- [x] `Die Domain suska.info hat schon eine gewisse Historie. Vor mir hatte
  ein tschechischer Künster, Čestmír Suška, die Domain und danach ein Ungarischs
Projekt um Produkte und Dienstleistungen untereinander tauschen können. laut
archive.org

```
Die Geschichte von suska.info
1. 19.09.2002 – Čestmír Suška. Die älteste bisher gefundene Website zeigt das Portfolio des tschechischen Bildhauers Čestmír Suška. Persönliche Künstlerwebsite mit virtueller Galerie.

2. 05.02.2003 – Domainregistrierung. Laut dem gefundenen WHOIS-Datensatz wird suska.info registriert. Als Inhaber ist Cestmir Suska angegeben.

3. 22.12.2014 – Ungarischer Suska-Kreis. Erster bisher gefundener Wayback-Snapshot der ungarischen Tauschgemeinschaft „Suska kör“.

4. 19.08.2019 – Website nicht mehr erreichbar. Statt der Tauschgemeinschaft erscheint eine generische Apache-Fehlerseite des Hostingproviders. Das deutet auf ein Hosting- oder Konfigurationsproblem hin, beweist aber noch keine endgültige Aufgabe.

5. 18.01.2022 – Deine Nutzung. Mein erster dokumentierter Eintrag erscheint. Damit beginnt die Atari-Ära von SUSKA.
```

Der Wechsel von einer Künstlerwebsite zu einem ungarischen Tauschkreis muss irgendwann zwischen 2003 und 2014 erfolgt sein. Das ist momentan unser größtes unbekanntes Zeitfenster.

in der Timeline soll auf den Künstler mit seiner aktuellen Webseite suska.cz verlinkt werden.
