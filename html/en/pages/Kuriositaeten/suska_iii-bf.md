Suska III-BF
---
description: The Suska-III-BF: a III-B with a much larger FPGA, of which only two were built
status: 200
order: 20
hinweis: Little is known about the III-BF. The information comes from emails, readmes and core projects. If you know one of the two boards, please get in touch!
---
The **Suska-III-BF** is a further development of the [Suska-III-B](?p=Suska_III-B/hardware). Only **two units** were built, both for developers.

The big difference from the III-B is the **much larger FPGA**. Otherwise the board is probably built largely like the III-B.

## What is known

| | III-B | III-BF |
|---|---|---|
| FPGA | Cyclone III EP3C25 | Cyclone 10 LP 10CL120 (according to the core project) |
| System controller | ATmega644, 8 MHz | ATmega649a, 16 MHz |
| ALTRAM | 16 MB | 32 bits wide, in the same chip as the ST RAM, therefore not faster |
| TOS flash | 8 MB, 16 slots | 8 MB, 16 slots |
| SD card | on the AVR (Gigafile and FPGA shell) | two µSD slots |
| FPGA shell | only reachable at power-on | permanent, with its own UARTs |
| Power supply | | USB-C |

More peculiarities from emails:

* JTAG and Active Serial are only available as pads for a pin adapter.
* The USB-C socket breaks off easily under load. Remedy: solder on two wires to supply power directly.
* With the larger FPGA, a Falcon core fits as well. The standard TOS collection has its own slots with TOS 4.04 for it.

## What remains of it

The AVR firmware of the BF lives on in the [Suska-IV-B](?p=Suska_IV-B/uebersicht). That is why the firmware of the IV-B is called `system-bf.hex`, and why its [FPGA shell](?p=Dokumentation/fpga-shell) identifies itself as "Suska-III-BF FPGA-Shell".

## Sources

* Emails (2022, 2024)
* Firmware readmes and [umatthe/suska-firmware](https://github.com/umatthe/suska-firmware)
* Configware 2K20A: projects `Suska-III-BF-Core-STE_68K10` and `Suska-III-BF-Core-STE_68K30`
* Release notes 2K26A
