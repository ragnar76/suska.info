Lindwurm
---
description: Lindwurm, a shooting game as a custom FPGA core for the Suska-IV-B, with mouse, keyboard, joystick or Atari Driving Controller
status: 200
order: 50
siehe: Games/grenzflug, Games/himmelswacht, Games/spinnennetz, Dokumentation/quartus_flashen
hinweis: A hobby project, tested on a Suska-IV-BH (HDMI). The core replaces the Atari only until the next power-off, nothing changes in the flash.
---
**Lindwurm** (German for "lindworm", a wingless dragon) is a shooting game as a custom FPGA core for the **Suska-IV-B**. In a cave full of crystals, a worm made of many segments winds its way down from the top. At the bottom you defend yourself with the crystal cannon. Every segment you hit turns into a crystal, and the worm splits into two parts at that point. It plays best with the mouse.

<img src="assets/images/games-lindwurm-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Lindwurm: title screen" alt="Dark cave with scattered turquoise crystals. In the middle LINDWURM in large letters, below it PRESS BUTTON TO PLAY and (c) by suska.info.">

<img src="assets/images/games-lindwurm-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Lindwurm: demo" alt="Lindwurm during the demo: at the top right a green worm with a golden head crawls between the turquoise crystals, some of which are already damaged and smaller. A purple bat flies at the bottom, and the cannon at the very bottom shoots upwards.">

## Controls

| Input | Effect |
|---|---|
| Mouse | cannon, left button fires |
| Keyboard | cursor keys, space bar fires |
| Joystick (joystick 1) | cannon, fire |
| Atari Driving Controller CX20 (joystick 1) | turning moves the cannon horizontally, the button fires |

Because the mouse is enabled, the system controller does not report joystick 0. The joystick and Driving Controller therefore belong on joystick 1.

## How to play

* The title screen appears after loading. Fire starts a game.
* The cannon moves freely in the lower area. If you hold fire, it shoots continuously, but there is only ever one shot in flight.
* When the worm hits the edge or a crystal, it drops down one row and turns around. Once at the bottom, it keeps wandering in the lower area, and single heads join in from the side.
* Crystals withstand three hits and get smaller each time.
* A **bat** flutters in a zigzag through the lower area and eats crystals.
* Points: head 100, segment 10, crystal 1, bat 300, 600 or 900, the closer it is to the cannon.
* If a segment or the bat touches you, you lose a life. Damaged crystals are then repaired (5 points each), and the rest of the worm starts again at the top. You get another life every 12,000 points.
* When the whole worm is gone, the screen says "WAVE CLEARED". The next worm is longer, from wave 4 on twice as fast, and the crystals change colour.
* After the last life it says "GAME OVER". A new game can only be started after three seconds.
* **Demo:** If there is no input for 15 seconds (60 seconds during a game), the computer plays by itself. Fire starts a game of your own, any other input takes you to the title screen.
* **Switch 10** on the board: up = sound on, down = mute.

One more thing: there are a few secrets hidden in this game. What they are and how to find them will not be revealed here.

## High scores on SD card

The game saves the five best results with initials on an SD card in the large "SD-Card" slot (see [two SD slots](?p=Suska_IV-B/anschluesse#two-sd-slots)).

* The card must be formatted with FAT12, FAT16 or FAT32. exFAT does not work.
* After a few seconds, the title screen changes to the high score list. Below it you can see whether the card was detected, for example "SD CARD OK".
* If your score is good enough for the list after "GAME OVER", you choose three characters with the Driving Controller, joystick, mouse or cursor keys and confirm each one with fire.
* The game creates the file `LINDWURM.HIG` by itself with the first entry. On a computer you can open it as text. To reset the list, simply delete the file.
* Without a card, the list is kept until you switch off.

**Warning:** The game writes to any FAT-formatted card in this slot. It is best to use a separate card instead of the Atari hard disk card, or to slide the write protection on.

## Download and loading

Everything is in **[lindwurm-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/lindwurm-iv-b.zip)** from the current release of this site: the finished configuration `LINDWURM_IV_B.sof`, VHDL sources, Quartus project and testbench. The latest state is also in the GitHub repository under [games/lindwurm-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/lindwurm-iv-b).

1. Download and unpack [lindwurm-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/lindwurm-iv-b.zip).
2. Connect the USB-Blaster to the JTAG connector of the Suska and open the Programmer in Quartus (see [Flashing with Quartus](?p=Dokumentation/quartus_flashen)).
3. In the Programmer, select the mode **JTAG**, add `LINDWURM_IV_B.sof` and click **Start**.

A `.sof` only ends up in the FPGA, not in the flash. After switching off and on again, the Suska starts as a perfectly normal Atari.

## Technical details

The core is completely standalone and needs nothing from the Suska core. The crystal field (40 × 30 cells) is in the internal memory of the FPGA, and the display logic always reads it one pixel ahead. Every segment of the worm follows the same rules as a head, so a new crystal in the middle of the worm diverts the rear part. The mouse arrives via the system controller (AVR) as Atari IKBD mouse packets. The core uses about 14,400 logic elements, around 18 % of the FPGA.
