# TODO: Offene Fragen zur Webseite

Punkte, die noch geklärt werden müssen. Sie stehen bewusst nicht auf der Webseite.
Ist ein Punkt geklärt, die passende Seite unter `html/pages/` ergänzen und den Punkt hier abhaken.

## Noch zu klären

- [ ] **III-B: Beschriftung des ISP-Steckers des System-Controllers.**
  Steht weder in den Mails noch im Repository noch in der Setup-Procedure; deren einziges Platinenfoto zeigt ein III-C.
  Betrifft: `Suska_III-B/flashen.md` (stand dort bis 12/2026 als „Offene Punkte“)
- [x] **IV-B: Ein oder zwei µSD-Slots?** Geklärt 12/2026: zwei Slots, „SD-Card“ (Oberseite, normal große SD) für die Atari-Festplatte und der unbeschriftete AVR-µSD-Slot (Lötseite, microSD) für die FPGA-Shell. Deshalb zeigt der Bestückungsplan der Oberseite nur einen Slot. Steht jetzt auf `Suska_IV-B/anschluesse.md`.
  In Mails ist von zwei µSD-Slots die Rede, der untere davon für den AVR. Der Bestückungsplan *2025.2* zeigt nur einen Slot „SD-Card“.
  Vermutlich unterscheiden sich die Board-Revisionen.
  Betrifft: `Suska_IV-B/tipps.md` (stand dort bis 12/2026 als „Offene Frage“), `Suska_IV-B/anschluesse.md`
- [ ] **III-B: Ein SD-Slot für beides?** Das III-B hat laut Blick aufs Board (12/2026) nur **einen** SD-Kartenslot.
  Zu prüfen: Nutzen Atari-Festplatte (Gigafile) und FPGA-Shell (Flashen, `init.txt`) dieselbe Karte?
  Wenn ja: Kann die Shell dann eine Atari-Festplatte lesen, oder braucht die Karte eine zusätzliche normale FAT-Partition?
  Auf der Seite steht bisher „unterer Slot“, das passt zu nur einem Slot nicht.
  Betrifft: `Suska_III-B/hardware.md` (Eckdaten), `Suska_III-B/anschluesse.md`, `Dokumentation/fpga-shell.md` (Tabelle „Verbindung herstellen“)
- [ ] **IV-B: Sind die Config-Schalter von außen erreichbar?** Ein Foto zeigt eine Gehäuseöffnung „sys config“.

## Widersprüche in den Quellen

Diese stehen auf der Webseite als Warnung für die Leser („im Zweifel ausprobieren“). Sobald geklärt, die Warnung durch die richtige Angabe ersetzen.

- [ ] **III-C Config-Schalter 3** (68K10-Core): Core-Listing „On = 68K00, Off = 68K10“, eine Mail sagt „Off = 68000“.
  Betrifft: `Suska_III-C/tipps.md`
- [ ] **III-B ALTRAM-Slots:** Doku „über `1000`“, Quellcode „über `0101`“, eine Mail „über `1010`“.
  Betrifft: `Suska_III-B/tipps.md`
- [ ] **III-B „Das Ausgabe-Gerät empfängt keine Daten“:** Hilft ein Core ohne Floppy wirklich? Bisher nur Vermutung.
  Betrifft: `Suska_III-B/tipps.md`
- [ ] **IV-B picoWifi 2:** ungetestet, nur das normale picoWifi ist bestätigt.
  Betrifft: `Suska_IV-B/tipps.md`, `Suska_IV-B/zubehoer.md`
- [ ] **TOS 1.x mit 68K10-Core:** Releasenotes 2K26A: „TOS 1.00–1.06 booten nicht mit 68K10/68K30L/68K30“. Die Seiten zum III-B und III-C sagen, beim 68K10-Core laufe ein TOS bei 0xFC0000 im 68000-Modus.
  Betrifft: `Dokumentation/allgemeine_tipps.md` (Bekannte Probleme), `Suska_III-C/tipps.md`, `Suska_III-B/tipps.md`
- [ ] **IV-B Extension-Board-Sequencer:** Laut Kopf des IV-B-Cores seit 2K25B eingebaut, laut Releasenotes 2K26A erst „the next upcoming feature“.
  Betrifft: `Suska_IV-B/uebersicht.md` (Ausblick)
- [ ] **III-B Schalter 1–2:** Readme der Daten-CD (2020) zeigt eine andere Belegung als die aktuelle Doku (core-abhängig).

## Fehler in den Upstream-Howtos (umatthe/suska4)

- [ ] `013_howto-sd-cards.md`: TOS 4 bootet angeblich über ACSI, seit Core 260409 nur noch über SCSI.
- [ ] `007_tos_suska-iv-b.md`: Endadressen der letzten Cartridge-Bereiche falsch (z. B. „0x740000 to 0x64ffff“).
