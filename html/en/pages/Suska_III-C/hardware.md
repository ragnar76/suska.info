Suska III-C Hardware
---
description: Design and components of the Suska-III-C
status: 200
order: 10
---
The Suska-III-C is an FPGA board by Inventronik (Wolfgang Förster and Jens Carroll), designed as an Atari ST/STE clone. All Atari chips are recreated in VHDL and run as an **IP core** in the FPGA. Whatever cannot be implemented in the FPGA (memory, converters, audio, power supply) is a separate component on the board. The board is completely open source.

## Key data

| | |
|---|---|
| FPGA | Altera Cyclone II, **EP2C35F484** (35,000 logic cells, the STE core needs about 20,000) |
| Config flash | EPCS16 (core storage, 2 MB) |
| RAM | SDRAM, up to 14 MB ST RAM plus 48 MB ALTRAM (depending on the core) |
| TOS flash | 64 Mbit, of which 4 MB can be used in 8 slots of 512 KB (selected with SW1) |
| Microcontrollers | 3 × Atmel AVR, see below |
| Power supply | 7–12 V via barrel jack (centre positive), power supply of about 1.5 A; protected against reverse polarity, fuse F1 2.5 AT |
| Circuit board | 8 layers, 234 × 140 mm, max. 27 mm high |

## Components

| Component | Function |
|---|---|
| ADV7125 | video DAC with 3 × 8 bits; 4 bits (STE) or 6 bits per colour are used, see solder jumpers SJ3–SJ8 |
| CS4299 | AC97 audio codec: line-in/out, CD-in, microphone, S/P-DIF |
| AD5302 | 2 × 8-bit audio DAC via SPI, replaces the DACs of the STE; the codec controls the volume |
| YM2149 channel | in the FPGA, amplified to speaker connector X17 and the monitor connector |
| DS1392 | real-time clock; a core module makes it RP5C15-compatible |
| DP83848C | Ethernet PHY, 10/100 Mbit (needs a matching core and driver) |
| MAX3421E | USB host controller via SPI (no Atari driver so far) |

## The three microcontrollers

| Controller | Chip | Task |
|---|---|---|
| System controller (IC39) | ATmega16, 8 MHz | on/off, FPGA start, old bootloader for TOS via X47 |
| PS/2 controller (IC36) | ATmega16, 4 MHz | PS/2 keyboard and mouse, buttons SW5/SW6 |
| SD card controller (IC37) | ATmega644, 16 MHz | SD card, runs the [FPGA shell](?p=Dokumentation/fpga-shell) for flashing cores and TOS |

The system and PS/2 controllers run the legacy firmware and normally do not need to be touched. The FPGA shell on the SDC AVR is optional but makes flashing much easier, see [Flashing the Suska III-C](?p=Suska_III-C/flashen).

## Cores

The original core recreates an **Atari STE**: CPU, Blitter, GLUE, MCU, DMA, Shifter, Shadow (LCD), WD1772, MFP 68901, YM2149, ACIA 6850 as well as IDE, ACSI and SCSI adapters.

There are now several variants:

| Core | Notes |
|---|---|
| STE 68K00 | classic STE |
| STE 68K10 | switchable between 68000 and 68010; the recommended choice together with EmuTOS and ALTRAM |
| STE 68K30L | 68030 without MMU, required for TOS 3.06 |
| Falcon (experimental) | STE with Combel and Videl, without DSP |

Current cores run at 16 MHz and support up to 14 MB ST RAM and 48 MB ALTRAM. Which TOS runs with which core is described under [Tips](?p=Suska_III-C/tipps).

## Handling the board

* Do not bend the board or apply sideways force to the connectors. Otherwise solder joints under the FPGA can come loose, and that cannot be repaired economically.
* Support the board from below when plugging in programming cables.
* Without a case, place it on an insulating surface. Bits of wire or paper clips can cause short circuits.

## Documents

* *Suska-III-C user manual* (Benutzerhandbuch), Rev. 1.4 (Inventronik, 2013), with circuit diagram and component placement plans
* Cores, sources and release notes: [experiment-s.de](http://www.experiment-s.de/en/download/)
