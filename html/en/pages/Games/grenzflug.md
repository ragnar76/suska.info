Grenzflug
---
description: Grenzflug, a side-scrolling shooter as a custom FPGA core for the Suska-IV-B, with keyboard, joystick or Atari Driving Controller
status: 200
order: 40
siehe: Games/lindwurm, Games/spinnennetz, Games/himmelswacht, Dokumentation/quartus_flashen
hinweis: A hobby project, tested on a Suska-IV-BH (HDMI). The core replaces the Atari only until the next power-off, nothing changes in the flash.
---
**Grenzflug** (German for "border flight") is a side-scrolling shooter as a custom FPGA core for the **Suska-IV-B**. A glider defends the settlers in a valley that repeats endlessly. Green **grabbers** pick up settlers and carry them upwards. If a grabber reaches the top, the settler is lost and the grabber turns into a red **hunter** that flies straight at you.

<img src="assets/images/games-grenzflug-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Grenzflug: title screen" alt="Purple evening sky with stars above a purple mountain range, two yellow settlers on the ground. At the top a bar with the score, a scanner and the remaining lives. In the middle GRENZFLUG in large letters, below it PRESS BUTTON TO PLAY and (c) by suska.info.">

<img src="assets/images/games-grenzflug-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Grenzflug: demo" alt="Grenzflug during the demo: a white glider fires light blue beams to the left at two green grabbers, below are the mountains with two settlers. The scanner at the top shows all enemies and settlers of the valley as dots.">

## Controls

| Input | Effect |
|---|---|
| Keyboard | cursor keys or W/A/S/D to fly, space bar shoots, B or Return sets off a shock wave |
| Joystick (joystick 0 or 1) | fly, fire shoots |
| Atari Driving Controller CX20 (joystick 1) | turning moves the glider up and down, the button shoots; left and right are then on the keyboard |

The Atari joystick has only one button, so the shock wave is only available on the keyboard.

## How to play

* The title screen appears after loading. Space bar or fire starts a game.
* Left and right give thrust, and the glider has inertia. When you turn around, the camera moves it to the other side of the screen so that you can see more of what is ahead.
* At the top centre, a **scanner** shows the whole valley with all enemies and settlers, the frame marks the visible section.
* If a grabber is shot down while carrying a settler, the settler falls: from a low height they land safely, otherwise you have to catch them in flight and set them down on the ground.
* The **shock wave** destroys all enemies on the screen. You have three per game.
* Points: 150 per enemy, 250 per rescued settler. After each wave there is a bonus for every remaining settler, and an extra life every 10,000 points.
* When all settlers are lost, there are only hunters. Every five waves the settlers come back.
* After a hit it briefly says "GET READY", after a wave "WAVE CLEARED", and after the last life "GAME OVER". A new game can then only be started after three seconds.
* **Demo:** If there is no input for 15 seconds (60 seconds during a game), the computer plays by itself. Fire starts a game of your own, any other input takes you to the title screen.
* **Switch 10** on the board: up = sound on, down = mute.

One more thing: there are a few secrets hidden in this game. What they are and how to find them will not be revealed here.

## High scores on SD card

The game saves the five best results with initials on an SD card in the large "SD-Card" slot (see [two SD slots](?p=Suska_IV-B/anschluesse#two-sd-slots)).

* The card must be formatted with FAT12, FAT16 or FAT32. exFAT does not work.
* After a few seconds, the title screen changes to the high score list. Below it you can see whether the card was detected, for example "SD CARD OK".
* If your score is good enough for the list after "GAME OVER", you choose three characters with the Driving Controller, joystick or cursor keys and confirm each one with fire.
* The game creates the file `GRENZFLU.HIG` by itself with the first entry. On a computer you can open it as text. To reset the list, simply delete the file.
* Without a card, the list is kept until you switch off.

**Warning:** The game writes to any FAT-formatted card in this slot. It is best to use a separate card instead of the Atari hard disk card, or to slide the write protection on.

## Download and loading

Everything is in **[grenzflug-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/grenzflug-iv-b.zip)** from the current release of this site: the finished configuration `GRENZFLUG_IV_B.sof`, VHDL sources, Quartus project and testbench. The latest state is also in the GitHub repository under [games/grenzflug-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/grenzflug-iv-b).

1. Download and unpack [grenzflug-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/grenzflug-iv-b.zip).
2. Connect the USB-Blaster to the JTAG connector of the Suska and open the Programmer in Quartus (see [Flashing with Quartus](?p=Dokumentation/quartus_flashen)).
3. In the Programmer, select the mode **JTAG**, add `GRENZFLUG_IV_B.sof` and click **Start**.

A `.sof` only ends up in the FPGA, not in the flash. After switching off and on again, the Suska starts as a perfectly normal Atari.

## Technical details

The core is completely standalone and needs nothing from the Suska core. There is no frame buffer: while one line of the picture is being output, the core fetches the matching lines for the next one from the bitmaps of all visible objects. The mountains are interpolated from 64 points, and the stars move past more slowly than the landscape. The game calculation runs after each frame as a sequence of several steps. The core uses about 15,100 logic elements, around 19 % of the FPGA.
