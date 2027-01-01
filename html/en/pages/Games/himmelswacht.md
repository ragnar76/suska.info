Himmelswacht
---
description: Himmelswacht, a missile defence game as a custom FPGA core for the Suska-IV-B, with mouse, keyboard, joystick or Atari Driving Controller
status: 200
order: 30
siehe: Games/pong, Games/ziegelei, Games/grenzflug, Games/lindwurm, Games/spinnennetz, Dokumentation/quartus_flashen
hinweis: A hobby project, tested on a Suska-IV-BH (HDMI). The core replaces the Atari only until the next power-off, nothing changes in the flash.
---
**Himmelswacht** (German for "sky watch") is a missile defence game as a custom FPGA core for the **Suska-IV-B**. Missiles fall from above onto six cities and three launch pads. You aim with the crosshair and send up interceptors whose explosions catch the attacking missiles.

<img src="assets/images/games-himmelswacht-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Himmelswacht: title screen" alt="Night sky with a colour gradient and stars, at the bottom green ground with six cities and three launch pads. In the middle HIMMELSWACHT in large letters, below it PRESS BUTTON TO PLAY and (c) by suska.info.">

<img src="assets/images/games-himmelswacht-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Himmelswacht: demo" alt="Himmelswacht during the demo: red missile trails run diagonally down from the top edge, light blue interceptors rise from the launch pads, with colourful round explosions in between. At the top left the score, in the middle the wave.">

## Controls

| Input | Effect |
|---|---|
| Mouse | crosshair, left button fires |
| Keyboard | cursor keys, space bar fires |
| Joystick (joystick 1) | crosshair, fire |
| Atari Driving Controller CX20 (joystick 1) | turning moves the crosshair horizontally, the button fires |

Because the mouse is enabled, the system controller does not report joystick 0. The joystick and Driving Controller therefore belong on joystick 1.

## How to play

* The title screen appears after loading. Fire starts a game.
* Fire sends an interceptor to the crosshair from the nearest launch pad that still has ammunition. It explodes there.
* Every missile that flies into an explosion is intercepted and explodes itself. This creates chain reactions.
* Each launch pad has 10 interceptors, the marks below it show how many are left. A hit on a launch pad destroys its remaining ammunition, a hit on a city destroys the city.
* Points: 25 per intercepted missile. After each wave you get 5 points for every remaining interceptor and 100 per city, then the launch pads are refilled. Each wave brings more and faster missiles.
* When all cities are destroyed, it says "GAME OVER". A new game can only be started after three seconds.
* **Demo:** If there is no input for 15 seconds (60 seconds during a game), the computer plays by itself. Fire starts a game of your own, any other input takes you to the title screen.
* **Switch 10** on the board: up = sound on, down = mute.

One more thing: there are a few secrets hidden in this game. What they are and how to find them will not be revealed here.

## High scores on SD card

The game saves the five best results with initials on an SD card in the large "SD-Card" slot (see [two SD slots](?p=Suska_IV-B/anschluesse#two-sd-slots)).

* The card must be formatted with FAT12, FAT16 or FAT32. exFAT does not work.
* After a few seconds, the title screen changes to the high score list. Below it you can see whether the card was detected, for example "SD CARD OK".
* If your score is good enough for the list after "GAME OVER", you choose three characters with the Driving Controller, joystick, mouse or cursor keys and confirm each one with fire.
* The game creates the file `HIMMELSW.HIG` by itself with the first entry. On a computer you can open it as text. To reset the list, simply delete the file.
* Without a card, the list is kept until you switch off.

**Warning:** The game writes to any FAT-formatted card in this slot. It is best to use a separate card instead of the Atari hard disk card, or to slide the write protection on.

## Download and loading

Everything is in **[himmelswacht-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/himmelswacht-iv-b.zip)** from the current release of this site: the finished configuration `HIMMELSWACHT_IV_B.sof`, VHDL sources, Quartus project and testbench. The latest state is also in the GitHub repository under [games/himmelswacht-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/himmelswacht-iv-b).

1. Download and unpack [himmelswacht-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/himmelswacht-iv-b.zip).
2. Connect the USB-Blaster to the JTAG connector of the Suska and open the Programmer in Quartus (see [Flashing with Quartus](?p=Dokumentation/quartus_flashen)).
3. In the Programmer, select the mode **JTAG**, add `HIMMELSWACHT_IV_B.sof` and click **Start**.

A `.sof` only ends up in the FPGA, not in the flash. After switching off and on again, the Suska starts as a perfectly normal Atari.

## Technical details

The core is completely standalone and needs nothing from the Suska core. There is no frame buffer: while one line of the picture is being output, the core works out where every missile trail and every explosion crosses the next line. During output, only these sections have to be compared. The game calculation runs after each frame as a sequence of several steps, and a serial divider calculates the slopes of the trajectories. The core uses about 14,200 logic elements, around 17 % of the FPGA.
