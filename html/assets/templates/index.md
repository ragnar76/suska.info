### Was sind Suskas?
Suskas sind Atari-kompatible Computer. Ihr Herzstück ist ein spezieller, programmierbarer Chip, ein so genannter FPGA. Darin läuft der Core, eine in VHDL entwickelte Nachbildung der Atari-Chips auf Logikebene. Das ist auch der große Unterschied zu Software-Emulatoren wie Hatari, Steem oder STonX: Dort muss der Prozessor des Hosts, also zum Beispiel deines PCs, das emulierte System berechnen. Das kann zu Verzögerungen führen, die sich dann mit Ruckeln oder einer langsameren Ausführung bemerkbar machen. Im FPGA arbeiten die nachgebildeten Custom-Chips wie Shifter, Blitter und GLUE dagegen gleichzeitig nebeneinander, so wie im Original. Daher sind Systeme, die einen FPGA verwenden, näher am Original.

<div class="board-grid">
<a class="board-tile text-reset text-decoration-none" href="?p=Suska_III-B/hardware"><div class="board-photo" style="background-image: url('assets/images/og-suska3b.jpg')" role="img" aria-label="Die Suska III-B im Gehäuse"></div><div class="board-body"><h4 class="board-name">Suska III-B</h4><div class="board-chip">Cyclone III EP3C25</div><p>Kompakter Atari-STE-Nachbau, seit 2020.</p></div></a>
<a class="board-tile text-reset text-decoration-none" href="?p=Suska_III-C/hardware"><div class="board-photo" style="background-image: url('assets/images/suska3c_web.jpg')" role="img" aria-label="Die Platine des Suska III-C"></div><div class="board-body"><h4 class="board-name">Suska III-C</h4><div class="board-chip">Cyclone II EP2C35</div><p>Der große Atari-ST/STE-Nachbau mit fast allen Original-Anschlüssen. Board und ST/STE-Core sind Open Source.</p></div></a>
<a class="board-tile text-reset text-decoration-none" href="?p=Suska_IV-B/uebersicht"><div class="board-photo" style="background-image: url('assets/images/suska4b.jpg'); background-position: center 20%" role="img" aria-label="Die Suska IV-B im Gehäuse"></div><div class="board-body"><h4 class="board-name">Suska IV-B</h4><div class="board-chip">Cyclone 10 LP · 68030</div><p>Der Falcon-kompatible Neuling von 2025, im kleinen Gehäuse mit USB und optional WLAN.</p></div></a>
</div>

### Wie funktionieren FPGAs?
FPGAs (Field-Programmable Gate Arrays) sind programmierbare integrierte Schaltkreise, die es ermöglichen, digitale Logikschaltungen auf Hardware-Ebene zu implementieren. Im Gegensatz zu fest verdrahteten ASICs (Application-Specific Integrated Circuits) können FPGAs nach der Herstellung durch den Benutzer oder den Entwickler programmiert werden, um bestimmte Funktionen auszuführen. Dies geschieht normalerweise durch das Konfigurieren von Verbindungen zwischen den Logikgattern innerhalb des FPGA.

Der Hauptvorteil von FPGAs besteht darin, dass sie eine hohe Flexibilität bieten, da Sie Ihre Schaltungen einfach durch das Ändern des Programmcodes anpassen können, ohne die physische Hardware ändern zu müssen. So ist es z.B. möglich, durch Wechseln des Programmcodes, beim MiST oder MiSTer System aus einem Atari ein Super Nintendo, einen Apple oder, schlimmer, einen Amiga zu machen.

### Was wird nachgebildet?
Fast alles. Wolfgang Förster, der „Erfinder“ der Suskas, hat neben dem Prozessor auch die Custom-Chips der Ataris in VHDL nachgebaut. Noch nicht dabei ist zum Beispiel der DSP des Falcon.

Welche Anschlüsse es gibt, hängt vom Board ab. Am meisten bietet das [III-C](?p=Suska_III-C/anschluesse): Dort lassen sich auch alte ACSI-Geräte, eine Original-Tastatur und ein Atari-Monitor anschließen. [III-B](?p=Suska_III-B/anschluesse) und [IV-B](?p=Suska_IV-B/anschluesse) sind kompakter und setzen auf moderneres Zubehör. Bei allen dreien kann man sowohl das TOS als auch den Core selbst austauschen.

### Wie alt ist das Projekt?
Wolfgang hat 2003 mit der Entwicklung begonnen, das erste Release kam 2006. Die Core-Sammlung 2K26A vom Juni 2026 nennt er deshalb die „20-Jahre-Sammlung“. Sie deckt neben ST, STE, Mega ST und Mega STE auch Stacy, ST-Book und Falcon ab. Einen eigenen TT-Core gibt es nicht, an seine Stelle tritt der Falcon-Core. Dazu kommen Erweiterungen wie SD-Karte, IDE, USB und eine ACSI-SCSI-Brücke. Mehr steht in den [Releasenotes 2K26A](http://download.experiment-s.de/Configware/2K26A/Releasenotes-2K26A.txt).

### Was noch?
Puh.... Keine Ahnung was ich hier noch schreiben soll. Der Rest verteilt sich auf die Unterseiten. Von daher...