Doom
---
description: Doom on the Suska-IV-B: a custom RISC-V computer inside the FPGA that runs the released Doom source code, with music, sound effects, saved games and add-on WADs from the SD card
status: 200
order: 70
siehe: Games/spinnennetz, Games/lindwurm, Suska_IV-B/hardware, Dokumentation/quartus_flashen
hinweis: A hobby project, tested on a Suska-IV-BH (HDMI). The core replaces the Atari only until the next power-off, nothing changes in the flash. Doom is a trademark of id Software, this project is not affiliated with them.
---
**Can it run Doom?** Yes! Unlike the other games here, this is not a game written in VHDL but a complete little computer inside the FPGA of the **Suska-IV-B**. It runs the original Doom source code, which id Software released under the GPL many years ago. It has nothing to do with Atari technology, it only uses the board.

<img src="assets/images/games-doom-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Freedoom on the Suska-IV-B: title screen" alt="Title screen of Freedoom Phase 1: a fighter in green armour with a chainsaw in front of a red background, next to a monster with blue horns.">

<img src="assets/images/games-doom-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Freedoom on the Suska-IV-B: demo" alt="View through a corridor with brown walls and a grey stone floor towards several enemies. At the bottom the pistol and the status bar with ammunition, health and face.">

The pictures show [Freedoom](https://freedoom.github.io/), free game data with its own levels, graphics and sounds.

## What you need

An SD card with FAT16 or FAT32 in the large "SD-Card" slot (see [two SD slots](?p=Suska_IV-B/anschluesse#two-sd-slots)). The root directory must contain:

* `DOOM.BIN` from the download below
* at least one game data file of up to 30 MB: `freedoom1.wad` or `freedoom2.wad` from the [Freedoom website](https://freedoom.github.io/download.html), or the WAD file from your own copy of Doom (The Ultimate Doom, Doom II, Final Doom)

Game data is not included in the download. If there are several games on the card, a selection appears at start-up. The loader recognises them by their content and shows their titles, the file name does not matter. Large game data files take just under 20 seconds to load.

## Add-on WADs

Additional levels work too, for example the Master Levels for Doom II or SIGIL. Simply copy the WAD files into the root directory as well. After you have chosen the game, a second list shows everything that fits it, along with the levels each file replaces.

* Only one add-on WAD works at a time. Up to 14 MB it always fits, larger ones only if they stay below 30 MB together with the game.
* **SIGIL** (`sigil.wad`) needs The Ultimate Doom and appears in the menu as the fifth episode.
* If a WAD does not replace the first level, the cheat `idclev` takes you there, for example `idclev07` for MAP07.
* Mods for other engines (Boom, GZDoom) and DEHACKED changes do not work.

## Controls

| Input | Effect |
|---|---|
| W, A, S, D | walk and strafe |
| Cursor keys, joystick | walk and turn |
| Mouse, horizontally | turn |
| Control, joystick fire, left mouse button | shoot |
| Space bar, right mouse button | doors and switches |
| `,` and `.` or Alternate + cursor | strafe |
| Shift | run |
| 1 to 7 | select weapon |
| Q, E | previous, next weapon |
| Tab, Esc | map, menu |
| F2, F3 | save, load |
| Ctrl + Alt + Del | restart, at any time |
| `*` on the numeric keypad | show frames per second |

## Good to know

* **Speed:** Measured on the board, the first two levels of the original Doom average just under 60 frames per second, with short drops to between 35 and 40. The first level of Freedoom is more demanding and averages 53, with 24 at the worst moment. If it gets too slow, the minus key (smaller picture) or F5 (coarser graphics) helps.
* **Saved games** are stored as files on the SD card, with separate names for each game, for example `FREE1SV0.DSG`. The write-protect slider must be open for this. It is best to use a separate card and not the one from your Atari.
* **Quitting:** After "Quit Game", any key takes you back to the selection.
* **Keyboard and mouse at the same time:** The keyboard may stop working. The cause is probably in the AVR firmware of the board. The only remedy is to disconnect the board from power for a moment.
* **Logging the frame rate:** Doom sends the frame rate to the UART_MFP connector every second (38400 baud, 8N1). The script `fps.py` from the download calculates the average and minimum per level from it, the instructions are in the README (in German).
* **Music** sounds like an early PC sound card with an FM synthesizer. You set the volume in the menu.
* If something is wrong with the card, the cause is shown in red on the screen, for example "DOOM.BIN NOT FOUND".

## Download and loading

Everything except the game data is in **[doom-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/doom-iv-b.zip)** from the current release of this site: the finished configuration `DOOM_IV_B.sof`, `DOOM.BIN`, the complete source code and the Quartus project. The latest state is also in the GitHub repository under [games/doom-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/doom-iv-b).

1. Download and unpack [doom-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/doom-iv-b.zip).
2. Copy `DOOM.BIN` and a game data file to the SD card and insert the card into the large slot.
3. Connect the USB-Blaster to the JTAG connector of the Suska and open the Programmer in Quartus (see [Flashing with Quartus](?p=Dokumentation/quartus_flashen)).
4. In the Programmer, select the mode **JTAG**, add `DOOM_IV_B.sof` and click **Start**.

The `.sof` and `DOOM.BIN` belong together. So always replace both after an update. A `.sof` only ends up in the FPGA, not in the flash. After switching off and on again, the Suska starts as a perfectly normal Atari.

## Technical details

* **Processor:** VexRiscv, a free RISC-V core (RV32IM) at 86 MHz with 16 KB of cache each for instructions and data
* **Memory:** the 64 MB SDRAM of the board with a custom controller, around 220 MB per second in blocks
* **Picture:** 320 × 200 with 256 colours from two frame buffers in the FPGA, doubled to 640 × 400. A drawing engine in the FPGA paints walls, floors and figures
* **Sound:** FM synthesizer with 18 voices for the music, plus eight channels for effects
* **Space:** about 9,400 logic elements, around 12 % of the FPGA, but 78 % of the internal memory

The Doom part is under the GPL 2, VexRiscv under the MIT licence. The port is based on [doomgeneric](https://github.com/ozkl/doomgeneric).
