
<div class="board-grid">
<a class="board-tile text-reset text-decoration-none" href="?p=Suska_III-B/hardware"><div class="board-photo" style="background-image: url('assets/images/og-suska3b.jpg')" role="img" aria-label="Die Suska III-B im Gehäuse"></div><div class="board-body"><h4 class="board-name">Suska III-B</h4><div class="board-chip">Cyclone III EP3C25</div><p>Kompakter Atari-STE-Nachbau, seit 2020.</p></div></a>
<a class="board-tile text-reset text-decoration-none" href="?p=Suska_III-C/hardware"><div class="board-photo" style="background-image: url('assets/images/suska3c_web.jpg')" role="img" aria-label="Die Platine des Suska III-C"></div><div class="board-body"><h4 class="board-name">Suska III-C</h4><div class="board-chip">Cyclone II EP2C35</div><p>Der große Atari-ST/STE-Nachbau mit allen Original-Anschlüssen, komplett Open Source.</p></div></a>
<a class="board-tile text-reset text-decoration-none" href="?p=Suska_IV-B/uebersicht"><div class="board-photo" style="background-image: url('assets/images/suska4b.jpg'); background-position: center 20%" role="img" aria-label="Die Suska IV-B im Gehäuse"></div><div class="board-body"><h4 class="board-name">Suska IV-B</h4><div class="board-chip">Cyclone 10 LP · 68030</div><p>Der Falcon-kompatible Neuling von 2025, im kleinen Gehäuse mit USB und optional WLAN.</p></div></a>
</div>

### Was sind Suskas?
Suskas sind Atari kompatible Computer die mit Hilfe eines speziellen Hardware-Chips, einem so genannten FPGA, in VHDL entwickelt werden und die Funktionalität eine Atari-Computers auf Transistorebene implementiert. Das ist auch der große Unterschied zu Software-Emulationen wie bei Hatari, Steem, STonX usw., bei einer Software-Emulation wird das emulierte System den Prozessors des Gasts berechnet was zu Verzögerungen führen kann die sich dann mit Ruckeln oder einer langsameren Ausführung bemerkbar machen. Ein FPGA arbeitet arbeitet genau so ab wie beim original, inklusive der Custom-Chips wie den Shifter, der Blitter oder die Glue. Daher sind Systeme die einen FPGA verwenden näher am original.

### Wie funktionieren FPGAs?
FPGAs (Field-Programmable Gate Arrays) sind programmierbare integrierte Schaltkreise, die es ermöglichen, digitale Logikschaltungen auf Hardware-Ebene zu implementieren. Im Gegensatz zu fest verdrahteten ASICs (Application-Specific Integrated Circuits) können FPGAs nach der Herstellung durch den Benutzer oder den Entwickler programmiert werden, um bestimmte Funktionen auszuführen. Dies geschieht normalerweise durch das Konfigurieren von Verbindungen zwischen den Logikgattern innerhalb des FPGA.

Der Hauptvorteil von FPGAs besteht darin, dass sie eine hohe Flexibilität bieten, da Sie Ihre Schaltungen einfach durch das Ändern des Programmcodes anpassen können, ohne die physische Hardware ändern zu müssen. So ist es z.B. möglich, durch Wechseln des Programmcodes, beim MiST oder MiSTer System aus einem Atari ein Super Nintendo, einen Apple oder, schlimmer, einen Amiga zu machen.

### Was wird nachgebildet?
Einfach alles. Wolfgang Förster, der "Erfinder" der Suskas hat so weit wie möglich an alles gedacht. Die Boards besitzt alle relevanten Steckverbinder, um den Betrieb auch älterer Atari Peripherie (ACSI, Keyboards, Monitore) zu ermöglichen. Die Hardware unterstützt ferner das Aufspielen neuer Betriebssysteme durch Bootstrap-Loader sowie das Ersetzen der FPGA-Konfiguration.

<!-- Bildquelle: Bestückungsplan der Suska-II, gefunden in einem Forum.
     Urheber und genaue Fundstelle noch nachtragen. -->
<figure class="page-figure page-figure-plan">
<img src="assets/images/suska2_pcb_top.jpg" width="723" height="434" loading="lazy" title="Bestückungsplan der Suska-II (Oberseite)" alt="Schwarzweiße Strichzeichnung der Oberseite einer Suska-II-Platine. Rundherum sind die Anschlüsse beschriftet: oben CF-Card, USB, SD-Card, Audio-Buchsen und DSP-Port, links Floppy, ACSI und Cartridge, unten Printer, zwei PS/2-Interfaces, Video-Ausgänge, RS232, MIDI In und Out und Atari-Keyboard, rechts Ethernet und zwei Monitoranschlüsse. In der Mitte das Altera-FPGA, Speicherchips und eine Knopfzelle.">
<figcaption>Bestückungsplan der Suska-II: Fast jeder Atari-Anschluss hat seinen Platz. · Quelle: Forum</figcaption>
</figure>

### Wie alt ist das Projekt?
Wolfgang hat 2003 mit der Entwicklung begonnen, das erste Release kam 2006. Die Core-Sammlung 2K26A vom Juni 2026 nennt er deshalb die „20-Jahre-Sammlung“. Sie bildet neben ST, STE, Mega ST und Mega STE auch Stacy, ST-Book, TT und Falcon nach, dazu Erweiterungen wie SD-Karte, IDE, USB und eine ACSI-SCSI-Brücke. Mehr steht in den [Releasenotes 2K26A](http://download.experiment-s.de/Configware/2K26A/Releasenotes-2K26A.txt).

### Was noch?
Puh.... Keine Ahnung was ich hier noch schreiben soll. Der Rest verteilt sich auf die Unterseiten. Von daher...