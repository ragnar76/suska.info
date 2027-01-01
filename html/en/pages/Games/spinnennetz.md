Spinnennetz
---
description: Spinnennetz, a shooting game as a custom FPGA core for the Suska-IV-B, made for the Atari Driving Controller, also playable with mouse, keyboard or joystick
status: 200
order: 60
siehe: Games/lindwurm, Games/grenzflug, Games/himmelswacht, Dokumentation/quartus_flashen
hinweis: A hobby project, tested on a Suska-IV-BH (HDMI). The core replaces the Atari only until the next power-off, nothing changes in the flash.
---
**Spinnennetz** (German for "spider's web") is a shooting game as a custom FPGA core for the **Suska-IV-B**. You are a spider at the edge of your web, looking in towards the centre. Insects crawl up the threads from there, and you shoot down the thread you are sitting on. It is made for the Atari Driving Controller: one detent is exactly one thread.

<img src="assets/images/games-spinnennetz-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Spinnennetz: title screen" alt="A round blue web of lines, seen from the front, with a small circle in the centre. Above it SPINNENNETZ in large letters, below it PRESS BUTTON TO PLAY and (c) by suska.info.">

<img src="assets/images/games-spinnennetz-spiel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Spinnennetz: demo" alt="Spinnennetz during the demo in wave 5: a red triangular web with a small triangle in the centre. On the left edge sits the yellow spider, firing yellow shots down the thread, while turquoise insects crawl up other threads. At the top are score, wave and lives.">

## Controls

| Input | Effect |
|---|---|
| Driving Controller (on X6) | one detent = one thread, turning left = anticlockwise, the button fires |
| Mouse | moving horizontally changes the thread, left button fires, right button web quake |
| Keyboard | cursor left/right (or A/D), space bar fires, B, Return or cursor down: web quake |
| Joystick on X6 | left/right, fire, down = web quake |

If you hold fire, the spider shoots continuously. Because the mouse is enabled, the Atari does not report joystick 0, so the joystick and Driving Controller belong on X6. Switch 10 turns the sound on and off.

## How to play

- **Beetles** crawl straight up and now and then spit a poison bubble towards the edge. **Hoppers** jump to neighbouring threads on the way.
- Any insect that reaches the edge crouches there **armoured**, and shots bounce off. Then it jumps towards the spider thread by thread. In mid-jump it is unprotected: a shot in the thread it is coming from or jumping to will hit it. So standing still and firing is often the best defence.
- If it lands in the spider's thread, or the spider runs into a crouching enemy, you lose a life immediately. If there is already an enemy on the edge, a new one comes from the opposite direction.
- The **web quake** is available twice per wave. The first one clears the whole web, including the armoured enemies. The second one only takes out one more enemy, preferably one on the edge.
- A wave is complete as soon as nothing more is coming and no enemy is left in the web. Those on the edge then simply disappear.
- After losing a life, all armoured enemies fall back to the centre and lose their armour.
- Every wave has a new web shape and new colours: circle, square, star, triangle, flower and open shapes such as a channel, where you cannot go any further at the ends. Each wave brings more and faster enemies.
- 3 lives, and another one every 10,000 points.
- If nobody plays for a while, the computer demonstrates the game. Fire starts a game of your own.

One more thing: there are a few secrets hidden in this game. What they are and how to find them will not be revealed here.

## High scores on SD card

The game saves the five best results with initials on an SD card in the large "SD-Card" slot (see [two SD slots](?p=Suska_IV-B/anschluesse#two-sd-slots)).

* The card must be formatted with FAT12, FAT16 or FAT32. exFAT does not work.
* After a few seconds, the title screen changes to the high score list. Below it you can see whether the card was detected, for example "SD CARD OK".
* If your score is good enough for the list after "GAME OVER", you choose three characters with the Driving Controller, joystick, mouse or cursor keys and confirm each one with fire.
* The game creates the file `SPINNENN.HIG` by itself with the first entry. On a computer you can open it as text. To reset the list, simply delete the file.
* Without a card, the list is kept until you switch off.

**Warning:** The game writes to any FAT-formatted card in this slot. It is best to use a separate card instead of the Atari hard disk card, or to slide the write protection on.

## Download and loading

Everything is in **[spinnennetz-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/spinnennetz-iv-b.zip)** from the current release of this site: the finished configuration `SPINNENNETZ_IV_B.sof`, VHDL sources, Quartus project and testbench. The latest state is also in the GitHub repository under [games/spinnennetz-iv-b](https://github.com/ragnar76/suska.info/tree/main/games/spinnennetz-iv-b).

1. Download and unpack [spinnennetz-iv-b.zip](https://github.com/ragnar76/suska.info/releases/download/{RELEASE}/spinnennetz-iv-b.zip).
2. Connect the USB-Blaster to the JTAG connector of the Suska and open the Programmer in Quartus (see [Flashing with Quartus](?p=Dokumentation/quartus_flashen)).
3. In the Programmer, select the mode **JTAG**, add `SPINNENNETZ_IV_B.sof` and click **Start**.

A `.sof` only ends up in the FPGA, not in the flash. After switching off and on again, the Suska starts as a perfectly normal Atari.

## Technical details

The core is completely standalone and needs nothing from the Suska core. Unlike the other games, Spinnennetz has a real frame buffer in the FPGA, and in fact two of them: while one picture is being displayed, a line drawer draws the next one into the other buffer. This creates the vector look made entirely of lines. A picture is finished after about 26,000 clock cycles, and there would be time for 420,000. The core uses about 13,700 logic elements, around 17 % of the FPGA, but almost half of the internal memory.
