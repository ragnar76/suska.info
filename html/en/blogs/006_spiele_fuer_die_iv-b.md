# Games for the Suska IV-B!
2026-12-12 by ragnar
---
description: Pong, Ziegelei, Himmelswacht and, since the edit, Grenzflug, Lindwurm and Spinnennetz: custom FPGA cores turn the Suska IV-B into a games console
author: ragnar
tags: [Atari, Suska, Suska IV-B, FPGA, VHDL, Spiele]
---
Actually, I only wanted to know whether I could get a core of my own onto the Suska IV-B at all. It began with a test picture made of colour bars. A few evenings later, this had turned into **three games**, which you can now find under the new menu item *Games*.

<img src="assets/images/games-ziegelei-titel.png" class="img-fluid mx-auto d-block mb-3" width="640" height="480" loading="lazy" title="Ziegelei: title screen" alt="At the top a colourful wall made of six rows of bricks, at the bottom the paddle with the ball. In the middle, ZIEGELEI in large letters, with PRESS BUTTON TO PLAY below.">

## The games

* **[Pong](?p=Games/pong):** The classic, against the computer. It deliberately does not play perfectly, otherwise it would be no fun.
* **[Ziegelei](?p=Games/ziegelei)** ("brickworks"): A wall breaker with 6 × 12 bricks and three balls. It plays best with the Atari Driving Controller.
* **[Himmelswacht](?p=Games/himmelswacht)** ("sky watch"): Missiles fall on six cities, and you intercept them with your own missiles. With chain reactions, waves and points for every city saved.

All three have a title screen, a demo mode when nobody has played for a while, and a proper "GAME OVER" at the end. You control them with the keyboard, a joystick or the Driving Controller, and Himmelswacht also with the mouse. Sound comes from the board's audio DAC, switch 10 turns it off.

## How do the games get onto the Suska?

The games are loaded as a `.sof` via JTAG, with a USB-Blaster and the Quartus Programmer. That way they only end up in the FPGA, not in the flash. After switching off and on again, the Suska is a perfectly normal Atari once more. So you cannot break anything.

For each game, the [current release](https://github.com/ragnar76/suska.info/releases/tag/{RELEASE}) contains a zip file with the finished `.sof`, the VHDL sources, the Quartus project and the testbenches. The links are also on the game pages.

## What I learned

The cores are completely standalone and need nothing from the Suska core. A few things were exciting nevertheless:

* **Quartus:** The Cyclone 10 LP of the IV-B needs Quartus Prime Lite 24.1. The old Quartus 13.1 does not know the chip.
* **Input:** Keyboard, joystick and mouse arrive via the system controller (AVR) using the Atari IKBD protocol. The AVR also talks to a foreign core, you just have to send it the right commands.
* **No frame buffer:** All three games calculate every pixel at the very moment it goes to the screen. For Himmelswacht, with its diagonal missile trails, this was the biggest puzzle.
* **Space:** Even Himmelswacht uses only about 10 % of the FPGA. There is room for plenty more.

## The small print

If you try the games: I would be happy to hear from you.

## Edit, 13 December 2026: three new games

It would not let me go. The three games have now become **six**:

* **[Grenzflug](?p=Games/grenzflug)** ("border flight"): A side-scrolling shooter. In your glider you protect the settlers in an endless valley from grabbers that carry them upwards. If a grabber makes it to the top, it turns into a hunter that flies straight at you. A radar at the top shows the whole valley.
* **[Lindwurm](?p=Games/lindwurm)** ("lindworm"): A worm made of many segments winds its way down through a cave full of crystals. Every segment you hit turns into a crystal, and the worm splits into two parts. It plays best with the mouse.
* **[Spinnennetz](?p=Games/spinnennetz)** ("spider's web"): You are a spider sitting at the edge of your web, and insects crawl up the threads from the centre. It is made for the Atari Driving Controller: one detent is exactly one thread.

<img src="assets/images/games-neue-spiele.png" class="img-fluid mx-auto d-block mb-3" width="1296" height="976" loading="lazy" title="Lindwurm and Grenzflug" alt="Four screenshots. Top, Lindwurm: on the left the title screen with turquoise crystals on a dark background, on the right the game with a green worm at the top right, crystals, and the cannon at the bottom. Bottom, Grenzflug: on the left the title screen above purple mountains, on the right a white glider shooting at green grabbers, with the radar bar above.">

<img src="assets/images/games-spinnennetz-uebersicht.png" class="img-fluid mx-auto d-block mb-3" width="1296" height="488" loading="lazy" title="Spinnennetz" alt="Two screenshots of Spinnennetz: on the left the title screen with a blue, round web of threads, on the right a red, triangular web with light blue insects crawling outwards along its threads and the yellow spider shooting at the left edge.">

In Lindwurm, the crystal field is kept in the FPGA's internal memory, whereas the first three games managed without any memory at all. These three are also available as zip files in the [current release](https://github.com/ragnar76/suska.info/releases/tag/{RELEASE}).
