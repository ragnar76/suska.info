Ziegelei
---
description: Ziegelei, a wall-breaking game as a custom FPGA core for the Suska-IV-B, with keyboard, joystick or Atari Driving Controller
status: 200
order: 20
siehe: Games/pong, Games/himmelswacht, Games/grenzflug, Games/lindwurm, Games/spinnennetz, Dokumentation/quartus_flashen
hinweis: A hobby project, tested on a Suska-IV-BH (HDMI). The core replaces the Atari only until the next power-off, nothing changes in the flash.
---
**Ziegelei** (German for "brickworks") is a wall-breaking game as a custom FPGA core for the **Suska-IV-B**: a paddle at the bottom, a wall of 6 × 12 bricks at the top, and three balls. It is most fun with the Atari Driving Controller.

<img src="assets/images/games-ziegelei-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Ziegelei: title screen" alt="At the top a colourful wall made of six rows of bricks, at the bottom the paddle with the ball. In the middle ZIEGELEI in large letters, below it PRESS BUTTON TO PLAY and (c) by suska.info.">

<img src="assets/images/games-ziegelei-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Ziegelei: demo" alt="Ziegelei during the demo: quite a few bricks are already missing from the colourful wall, the ball is flying between wall and paddle. At the top left the score, in the middle the number of the wall, on the right the remaining balls.">

## Controls

| Input | Effect |
|---|---|
| Keyboard | cursor left/right or A/D, space bar launches the ball |
| Joystick (joystick 0 or 1) | left/right, fire |
| Atari Driving Controller CX20 (joystick 0 or 1) | turning moves the paddle, the button launches the ball |

The Driving Controller is detected automatically as soon as you turn it. LED3 then lights up.

## How to play

* The title screen appears after loading. Space bar or fire starts a game.
* At the beginning and after every loss, the ball sits on the paddle. Fire launches it.
* Where the ball hits the paddle determines the angle: steep in the middle, shallow at the ends.
* Points per brick: top row 6, bottom row 1. A full wall is worth 252 points.
* The ball gets faster every 12 bricks. When the wall is cleared, a new one appears and the ball starts faster (up to wall 9).
* After the last ball it says "GAME OVER". A new game can only be started after three seconds.
* **Demo:** If there is no input for 15 seconds (60 seconds during a game), the computer plays by itself. Fire starts a game of your own, any other input takes you to the title screen.
* **Switch 10** on the board: up = sound on, down = mute.

One more thing: there are a few secrets hidden in this game. What they are and how to find them will not be revealed here.

## High scores on SD card

The game saves the five best results with initials on an SD card in the large "SD-Card" slot (see [two SD slots](?p=Suska_IV-B/anschluesse#two-sd-slots)).

* The card must be formatted with FAT12, FAT16 or FAT32. exFAT does not work.
* After a few seconds, the title screen changes to the high score list. Below it you can see whether the card was detected, for example "SD CARD OK".
* If your score is good enough for the list after "GAME OVER", you choose three characters with the Driving Controller, joystick or cursor keys and confirm each one with fire.
* The game creates the file `ZIEGELEI.HIG` by itself with the first entry. On a computer you can open it as text. To reset the list, simply delete the file.
* Without a card, the list is kept until you switch off.

**Warning:** The game writes to any FAT-formatted card in this slot. It is best to use a separate card instead of the Atari hard disk card, or to slide the write protection on.

## Download and loading

Everything is in **[ziegelei-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/ziegelei-iv-b.zip)** from the current release of this site: the finished configuration `ZIEGELEI_IV_B.sof`, VHDL sources, Quartus project and testbench. The latest state is also in the GitHub repository under [games/ziegelei-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/ziegelei-iv-b).

1. Download and unpack [ziegelei-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/ziegelei-iv-b.zip).
2. Connect the USB-Blaster to the JTAG connector of the Suska and open the Programmer in Quartus (see [Flashing with Quartus](?p=Dokumentation/quartus_flashen)).
3. In the Programmer, select the mode **JTAG**, add `ZIEGELEI_IV_B.sof` and click **Start**.

A `.sof` only ends up in the FPGA, not in the flash. After switching off and on again, the Suska starts as a perfectly normal Atari.

## Technical details

The core is completely standalone and needs nothing from the Suska core. The picture is 640 × 480 at 60 Hz without a frame buffer: every pixel is calculated at the moment it is output. The game calculation runs in three steps after each frame, because it could not finish in a single clock cycle at 25 MHz. Input arrives via the system controller (AVR) using the Atari IKBD protocol, the sound goes through the audio DAC. The core uses about 8,700 logic elements, around 11 % of the FPGA.
