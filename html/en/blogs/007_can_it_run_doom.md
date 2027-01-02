# Can it run Doom?
2027-01-01 by ragnar
---
description: Doom runs on the Suska IV-B, on a custom RISC-V computer inside the FPGA, with music, sound effects and SD card
author: ragnar
tags: [Atari, Suska, Suska IV-B, FPGA, VHDL, RISC-V, Doom, Spiele]
---
After six games of my own for the Suska IV-B, the question came up that sooner or later comes up for any piece of hardware: **Can it run Doom?** The answer is: yes!

<img src="assets/images/games-doom-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Freedoom on the Suska IV-B: title screen" alt="Title screen of Freedoom Phase 1: a fighter in green armour with a chainsaw in front of a red background, next to a monster with blue horns.">

<img src="assets/images/games-doom-board.jpg" class="img-fluid mx-auto d-block mb-3" width="1130" height="900" loading="lazy" title="Doom on the Suska IV-B" alt="Desk with lots of cables: the Suska IV-B at the front left, next to it a USB-Blaster, joystick and keyboard, behind them a monitor running Doom.">

## A computer instead of a game

Pong, Lindwurm and the others are written directly in VHDL. For Doom that makes no sense, the game is far too big. Fortunately, id Software released the source code under the GPL many years ago. So all you need is a computer to run it on. And that can be built into the FPGA.

This computer has nothing to do with an Atari. It only uses the board: the FPGA, the SDRAM, the SD slot, HDMI, the audio DAC and the input devices.

## In four steps

1. **Memory:** First came a controller for the 64 MB of SDRAM, together with a memory test. After 26 passes without an error and about 220 MB per second, it was clear that this could work.
2. **Processor:** Then VexRiscv joined in, a free RISC-V core. It runs at 64.5 MHz straight from the SDRAM and at first only wrote text to the screen.
3. **Picture and input:** A loader fetches Doom and the game data from the SD card. The picture has the classic 320 × 200 pixels with 256 colours. In this step the game ran for the first time, still without any sound.
4. **Sound:** The music is played by an FM synthesizer with 18 voices inside the FPGA. It sounds like an early PC sound card. On top of that come up to eight sound effects at once.

<img src="assets/images/games-doom-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Freedoom on the Suska IV-B: demo" alt="View through a corridor with brown walls and a grey stone floor towards several enemies. At the bottom the pistol and the status bar with ammunition, health and face.">

## How fast is it?

On the first attempt it managed between 4 and 39 frames per second, depending on the scene. Outdoors in particular, with large areas and many enemies, it became a slide show. Larger caches (16 KB each for instructions and data) and faster drawing routines helped. After that it reached **14 to 35 frames per second** in the opening demo. The `*` key on the numeric keypad shows the frame rate.

The logic takes up surprisingly little space: the whole computer uses only about 7 % of the logic in the FPGA, less than Himmelswacht. In return it needs 59 % of the internal memory, mainly for the picture and the caches.

## Try it yourself

The guide with controls and download is on the **[Doom](?p=Games/doom)** page. In short, you need:

* an SD card with FAT16 or FAT32 in the large slot
* `DOOM.BIN` and the `.sof` from the [current release](https://github.com/ragnar76/suska.info/releases/tag/{RELEASE})
* a game data file

The game data is not included, because only the source code was released. If you own a copy of Doom, you can use its WAD file. Everyone else can use [Freedoom](https://freedoom.github.io/), which has its own levels, graphics and sounds and is free. The pictures here come from it, too.

It is loaded via JTAG like the other games. After switching off and on again, the Suska is a perfectly normal Atari once more.

## Update, 2 January 2027

This section used to list what was still missing: saved games that survive switching off, and a bit more speed. Both are here now.

* **Speed:** A dedicated drawing engine in the FPGA paints walls, floors and figures, and the processor runs at 86 instead of 64.5 MHz. Measured on the board, the first two levels of the original Doom now average **just under 60 frames per second**, the first level of Freedoom **53**. The space needed rises to around 12 % of the logic and 78 % of the internal memory.
* **Saved games** are stored as files on the SD card.
* **More games and levels:** Doom II, Final Doom and add-on WADs such as the Master Levels work too, SIGIL even as a fifth episode.
* **Controls:** W, A, S, D and the mouse, plus a restart with Ctrl + Alt + Del.

The details are on the [Doom](?p=Games/doom) page.

## Thanks

To id Software for releasing the source code, and to everyone working on [doomgeneric](https://github.com/ozkl/doomgeneric), VexRiscv and Freedoom.
