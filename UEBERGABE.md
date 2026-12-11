# Übergabe aus claude.ai (Stand 2026-12-07)

## Ziel
Webseite suska.info pflegen. Konkrete Flash-Anleitungen je Board erstellen und auf die Seite bringen.

## Quellen
- `mails/Suska` – mbox-Export aus Thunderbird (Udos Mails, v. a. Okt. 2021, Sept. 2025)
- `refs/suska4` – Git-Repo Suska IV-B (Firmware, Configware, Tos, Documents)
- `refs/suska`, `refs/gemischt` – weitere gesammelte Unterlagen
- `html/` – Quellen der Webseite (PHP + Parsedown, Inhalte als Markdown in `pages/` und `blogs/`)

## Bisher erledigt
Drei Anleitungen in `anleitungen/` (noch nicht in `html/pages/` übernommen):
- `suska-iii-c.md` – AVR (avrdude, Fuses), Core (as-write / ByteBlaster), TOS-Slots über SW1 2–4, COLDROM.PRG
- `suska-iii-b.md` – III-B (ATmega644) und BF (ATmega649a), Core, TOS-Kollektion mit 16 Slots, Config-Schalter
- `suska-iv-b.md` – system-bf.hex auf ATmega649 (avrdude mit -F), Anschlüsse, Core-Update, as-getid-Warnung,
  ab Core 20260409 einzelne TOS-Slots und SCSI-Boot, Config-Schalter 1–10, LEDs, Gehäuse öffnen

## Noch offen
- III-B/BF: Beschriftung des ISP-Steckers auf dem Board
- ~~III-B: Bootvorgang anhalten~~ geklärt: beim Einschalten am Terminal schnell eine Taste drücken (Udo, 2022)

## Widersprüche (an Udo/Wolfgang weitergeben)
- IV-B: Udo schreibt von zwei µSD-Slots, Bestückungsplan zeigt nur einen
- `013_howto-sd-cards.md`: TOS 4 bootet angeblich über ACSI, seit Core 260409 nur noch SCSI
- `007_tos_suska-iv-b.md`: Endadressen der letzten Cartridge-Bereiche falsch (z. B. 0x740000 to 0x64ffff)
- ~~Terminal: Userguide sagt Local Echo an, Udo schrieb „ohne Local-Echo“~~ geklärt (Udo, 12/2026): FPGA-Shell mit Local Echo an, EmuCON am MFP-UART besser aus

## refs/ durchsucht (2026-12-07, Claude Code)
Ergiebig waren:
- `refs/gemischt/Suska-III-B setup procedure.odt` (identisch auf der Daten-CD): Fuses III-B, `-B 10` bei fabrikneuem AVR, HFuse-Alternative 0xC9 (WDTON)
- `refs/gemischt/3-c/Suska-III-C Benutzerhandbuch-Rev. 1.4.pdf`: Stecker-Nummern (X42 ISP_SDC, X43 SDC_DEBUG, X46 ISP_SYSCTRL, X47 SYSCTRL_DEBUG, X38 ISP_PS2, X3 ASISP), SW1-Offset-Tabelle, alter suska-flasher-Weg über X47 mit SW7/SW8, Lötbrücke SJ9
- `refs/suska/Daten-CD_DVD (03 Jan 22)/`: readme.txt (Tasten, alte Schalterbelegung 1–2), userguide.txt, ältere TOS-Kollektion, B-Cores 2K21A
- `refs/gemischt/3-c/Firmware/firmware-readme.txt`: ältere BF-HFuse 0x97 (JTAG an), Repo 2025 sagt 0xD7

Nichts Neues: alte suska.info (`suskainfo/export`, nur Baustellenseiten), `suska.html` (= III-C-Handbuch), `SUSKA/` (HD-Image-Inhalt), `download.experiment-s.de` (VHDL/Configware), `kicad/` (Adapterplatinen), GigaFile-PDFs.
Das Programm `suska-flasher` liegt nirgends in refs/.

## Weitere Widersprüche
- BF-HFuse: alte Readme 0x97, Repo 0xD7
- III-B-Schalter 1–2: CD-Readme 2020 andere Belegung als aktuelle Doku (core-abhängig)

- III-C Config-Schalter 3 (68K10-Core): Core-Listing „On = 68K00“, Udo-Mail „off = 68k00“
- III-B ALTRAM-Slots: Doku „> 1000“, Quellcode „> 0101“, Udo auch „> 1010“
- III-C Config-Schalter: Belegung seit Cores 12/2021 neu (Handbuch Rev. 1.4 zeigt alte)

## Nächste Schritte
- Erledigt (2026-12-07): Flash-Seiten `html/pages/<Board>/flashen.md` (erzeugt aus `anleitungen/`,
  Quelle bleibt `anleitungen/`), `Dokumentation/avr_flashen.md` und `fpga-shell.md` neu geschrieben,
  `quartus_flashen.md` korrigiert (13.0 für III-Boards, aktuelle Version für IV-B; .sof = JTAG), Tabellen-CSS
- Erledigt: `anschluesse.md` und `tipps.md` je Board, neue Seite `Dokumentation/allgemeine_tipps.md`
  (Tipps aus den Mails, Auszug: `mails/Suska` → Textextrakt ohne Zitate)
- Erledigt (2026-12-08): `hardware.md` je Board, `Suska_IV-B/uebersicht.md`; externe Markdown-Links bekommen
  automatisch target="_blank" (ParsedownClasses.php). Keine Platzhalterseiten mehr.
- III-BF hat laut Core-Projekt ein Cyclone 10 LP (10CL120), nicht Cyclone III → Quartus-Tabelle angepasst
- Offen: Foto der IV-B zeigt Gehäuseöffnung "sys config" – sind die DIP-Schalter von außen erreichbar?
- Lokale Vorschau: `php -S 127.0.0.1:8088 -t html` (auch in `.claude/launch.json`)
