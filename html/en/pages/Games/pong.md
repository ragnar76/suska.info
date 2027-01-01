Pong
---
description: Pong as a custom FPGA core for the Suska-IV-B, against the computer, with keyboard, joystick or Atari Driving Controller
status: 200
order: 10
siehe: Games/ziegelei, Games/himmelswacht, Games/grenzflug, Games/lindwurm, Games/spinnennetz, Dokumentation/quartus_flashen
hinweis: A hobby project, tested on a Suska-IV-BH (HDMI). The core replaces the Atari only until the next power-off, nothing changes in the flash.
---
The classic among video games as a custom FPGA core for the **Suska-IV-B**. You play on the right, the computer plays on the left. The first to reach 9 points wins.

<img src="assets/images/games-pong-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Pong: title screen" alt="Black screen with a white border at the top and bottom and a dashed centre line. In the middle PONG in large letters, below it PRESS BUTTON TO PLAY and (c) by suska.info.">

<img src="assets/images/games-pong-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Pong: demo" alt="Pong playing field in black and white: a white paddle each on the left and right, the yellow ball between them. At the top the scores of both sides in large digits.">

## Controls

| Input | Effect |
|---|---|
| Keyboard | cursor up/down or W/S, space bar starts |
| Joystick (joystick 0 or 1) | up/down, fire starts |
| Atari Driving Controller CX20 (joystick 0 or 1) | turning moves the paddle |

The Driving Controller is detected automatically as soon as you turn it. LED3 then lights up. The reset buttons clear the detection.

## How to play

* The title screen appears after loading. Space bar or fire starts a game.
* The computer is deliberately not perfect: it only reacts when the ball has almost reached the middle, and it aims slightly off in every rally.
* The ball gets faster with every paddle hit. Where it hits the paddle determines the angle at which it bounces off.
* At the end it says "GAME OVER" with "YOU WIN" or "YOU LOSE". A new game can only be started after three seconds, so that a last key press does not immediately begin one.
* **Demo:** If there is no input for 15 seconds (60 seconds during a game), the computer plays on both sides. Fire starts a game of your own, any other input takes you to the title screen.
* **Switch 10** on the board: up = sound on, down = mute.

One more thing: there are a few secrets hidden in this game. What they are and how to find them will not be revealed here.

## Download and loading

Everything is in **[pong-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/pong-iv-b.zip)** from the current release of this site: the finished configuration `PONG_IV_B.sof`, VHDL sources, Quartus project and testbench. The latest state is also in the GitHub repository under [games/pong-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/pong-iv-b).

1. Download and unpack [pong-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/pong-iv-b.zip).
2. Connect the USB-Blaster to the JTAG connector of the Suska and open the Programmer in Quartus (see [Flashing with Quartus](?p=Dokumentation/quartus_flashen)).
3. In the Programmer, select the mode **JTAG**, add `PONG_IV_B.sof` and click **Start**.

A `.sof` only ends up in the FPGA, not in the flash. After switching off and on again, the Suska starts as a perfectly normal Atari.

## Technical details

The core is completely standalone and needs nothing from the Suska core. The picture is 640 × 480 at 60 Hz, and the game is calculated once per frame during the blanking interval. Keyboard, joystick and Driving Controller arrive via the system controller (AVR) using the Atari IKBD protocol, the sound goes through the audio DAC of the board. The core uses about 2,300 logic elements, around 3 % of the FPGA.
