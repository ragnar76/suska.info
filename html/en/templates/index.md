
<div class="board-grid">
<a class="board-tile text-reset text-decoration-none" href="?p=Suska_III-B/hardware"><div class="board-photo" style="background-image: url('assets/images/og-suska3b.jpg')" role="img" aria-label="The Suska III-B in its case"></div><div class="board-body"><h4 class="board-name">Suska III-B</h4><div class="board-chip">Cyclone III EP3C25</div><p>A compact Atari STE clone, available since 2020.</p></div></a>
<a class="board-tile text-reset text-decoration-none" href="?p=Suska_III-C/hardware"><div class="board-photo" style="background-image: url('assets/images/suska3c_web.jpg')" role="img" aria-label="The Suska III-C circuit board"></div><div class="board-body"><h4 class="board-name">Suska III-C</h4><div class="board-chip">Cyclone II EP2C35</div><p>The big Atari ST/STE clone with all the original connectors, completely open source.</p></div></a>
<a class="board-tile text-reset text-decoration-none" href="?p=Suska_IV-B/uebersicht"><div class="board-photo" style="background-image: url('assets/images/suska4b.jpg'); background-position: center 20%" role="img" aria-label="The Suska IV-B in its case"></div><div class="board-body"><h4 class="board-name">Suska IV-B</h4><div class="board-chip">Cyclone 10 LP · 68030</div><p>The Falcon-compatible newcomer of 2025, in a small case with USB and optional Wi-Fi.</p></div></a>
</div>

### What are Suskas?
Suskas are Atari-compatible computers built around a special hardware chip, a so-called FPGA. They are developed in VHDL and recreate the functions of an Atari computer at the hardware level. That is the big difference from software emulators such as Hatari, Steem or STonX: there, the host's processor has to calculate the emulated system, which can cause delays that show up as stuttering or slower execution. An FPGA works just like the original, including the custom chips such as the Shifter, the Blitter or the Glue. Systems that use an FPGA are therefore closer to the original.

### How do FPGAs work?
FPGAs (Field-Programmable Gate Arrays) are programmable integrated circuits that make it possible to implement digital logic in hardware. Unlike hard-wired ASICs (Application-Specific Integrated Circuits), FPGAs can be programmed by the user or developer after manufacturing to perform specific functions. This is normally done by configuring the connections between the logic gates inside the FPGA.

The main advantage of FPGAs is their flexibility: you can adapt a circuit simply by changing the program code, without having to change the physical hardware. On a MiST or MiSTer system, for example, swapping the program code turns an Atari into a Super Nintendo, an Apple or, worse, an Amiga.

### What is recreated?
Simply everything. Wolfgang Förster, the "inventor" of the Suskas, has thought of everything as far as possible. The boards have all the relevant connectors, so older Atari peripherals (ACSI, keyboards, monitors) can be used as well. The hardware also supports installing new operating systems via a bootstrap loader and replacing the FPGA configuration.

### How old is the project?
Wolfgang started development in 2003, and the first release came out in 2006. That is why he calls the core collection 2K26A of June 2026 the "20 years collection". Besides ST, STE, Mega ST and Mega STE, it also recreates the Stacy, ST Book, TT and Falcon, plus extensions such as SD card, IDE, USB and an ACSI-SCSI bridge. You can find more in the [2K26A release notes](http://download.experiment-s.de/Configware/2K26A/Releasenotes-2K26A.txt).

### What else?
Phew... No idea what else to write here. The rest is spread across the subpages. So off you go...
