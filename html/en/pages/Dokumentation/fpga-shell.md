FPGA shell
---
description: The FPGA shell of the Suska boards: connection, terminal and commands
status: 200
order: 10
os: linux
---
The **FPGA shell** is the firmware on the Suska's AVR microcontroller. It runs over a serial port and can:

* switch on the board and initialise the FPGA (III-B, IV-B)
* handle the PS/2 keyboard and mouse (III-B, IV-B)
* write a new FPGA core to the **config flash**
* fill the **TOS flash** with operating systems
* run debug and test functions

On the III-B and IV-B, the shell is mandatory and installed at the factory. On the III-C it is optional and may first have to be flashed to the SD card controller, see [Flashing the AVR](?p=Dokumentation/avr_flashen).

## 1. Making the connection

You need a **USB serial adapter** (UART, e.g. with FT232 or CP2102, or the [download adapter](?p=Suska_IV-B/zubehoer#download-adapter) from Inventronik, which fits all Suskas) and an SD card with **FAT16 or FAT32** (max. 32 GB).

| Board | Connector | SD card |
|---|---|---|
| III-C | SDC_DEBUG (X43): pin 1 TxD, pin 2 RxD, pin 3 GND | SD slot X41 (underside of the board) |
| III-B | 3-pin UART connector | SD slot (full size), the same card as the hard disk |
| IV-B | AVR-Debug | AVR µSD slot (microSD, solder side) |

If the adapter has a voltage switch, set it to **5 V**. TxD of the adapter goes to RxD of the board and vice versa.

The card for the shell must be **formatted normally** (MBR, FAT16 or FAT32 with 512-byte sectors), otherwise the shell reports an [error](#error-messages-at-start-up) at start-up. On the IV-B, the shell has its own microSD card in the AVR µSD slot. The Atari's hard disk is in the "SD-Card" slot, see [two SD slots](?p=Suska_IV-B/anschluesse#two-sd-slots). On the III-C, the hard disk is a CF card and the SD card belongs to the shell alone. On the III-B, the shell files and the hard disk are on the same SD card.

## 2. Setting up the terminal

* **38400 baud, 8N1** (8 data bits, no parity, 1 stop bit)
* no hardware handshake
* local echo **on**

Only if you use an EmuCON on the MFP UART is it better to turn off local echo there.

On Linux, for example, it works like this:

```
picocom -b 38400 -c /dev/ttyUSB0
```

`-c` turns on local echo. `minicom -D /dev/ttyUSB0 -b 38400` works as well, there you turn on local echo with Ctrl+A followed by E. On Windows you can use Tera Term or PuTTY, for example.

It is best to connect the adapter **before** switching on, then you will see the start message. If the prompt `fpga-shell:>` does not appear, press Return once.

## 3. Commands

`help` lists all available commands.

#### General

| Command | Function |
|---|---|
| `info` | information about the FPGA core and firmware |
| `ls` | show the contents of the SD card |
| `cat file.txt` | show a file as text |
| `hex file.bin` | show a file as a hex dump |
| `do file.bat` | run commands from a file |
| `reset` | III-B and IV-B: switch the system off (switch on again with `#`). III-C: restart the AVR, read the SD card again |
| `res 0/1/2` | reset pin of the FPGA: 0 = inactive, 1 = active, 2 = pulse of 0.5 s |
| `cres 0/1/2` | core reset pin of the FPGA, values as for `res` |

If there is a file **`init.txt`** on the SD card, it is run automatically at power-on, as with `do`, see [below](#4-automatically-at-start-up-init-txt).

#### Config flash (FPGA core)

| Command | Function |
|---|---|
| `as-getid` | show the type of the config flash |
| `as-read backup.rbf` | back up the contents of the config flash to a file |
| `as-write core.rbf` | write a core from an `.rbf` file to the config flash |

After `as-write`, switch the board off and on again so that the FPGA loads the new core.

#### TOS flash

| Command | Function |
|---|---|
| `f-dump offset count` | hex dump of the flash (count in 16-bit words) |
| `f-read offset count file` | back up a flash area to a file |
| `f-erase` | erase the entire flash (IV-B: `f-erase all` or `f-erase <slot>`) |
| `f-write offset file` | write a file to the flash starting at the offset (IV-B: also `f-write <slot> file`) |

How TOS is flashed differs considerably between the boards. Details are on the board pages:

* [Flashing the Suska III-C](?p=Suska_III-C/flashen): 8 slots via switches SW1 2–4, each slot individually
* [Flashing the Suska III-B](?p=Suska_III-B/flashen): one TOS collection with 16 slots in one go
* [Flashing the Suska IV-B](?p=Suska_IV-B/flashen): collection or, from core 20260409 on, single slots

#### Other

Further commands such as `puzzle` (benchmark), `sd` (file server for the Multicomp core) or `r-write` are meant for testing. They can interfere with normal operation, for example the PS/2 keyboard then stops working.

## 4. Automatically at start-up: `init.txt`

If there is a file **`init.txt`** in the root directory of the shell card, the shell processes it at power-on, just like with `do`. You can use it, for example, to show the versions or print a greeting of your own.

* **The `init.txt` is deleted after start-up.** So it only runs once. If you want it again at the next power-on, you have to copy it to the card again.
* **One command per line.** Anything you can type by hand is allowed.
* **Each line is shown in angle brackets before it is run**, e.g. `<info>`.
* **Empty lines** do no harm, but appear as `<>`. The line break after the last command causes this too. To avoid it, save the file without a trailing line break, e.g. with `printf`.
* **There is no `echo` command.** To print text, show a second file with `cat`. `cat` first prints two diagnostic lines (`Parameter:` and `Para filename:`).
* **Lines must be no more than 78 characters wide**, otherwise the terminal wraps at 80 columns. For files with Windows line endings (CR/LF), 77 is safer.

> **Warning:** Commands that write or erase something (`f-erase`, `f-write`, `as-write`) have no place in `init.txt`. They would run at power-on without confirmation, before you can intervene.

### Example

On Linux, the easiest way to create the `init.txt` is like this, which also leaves out the line break at the end:

```
printf 'info\ncat hello.txt' > init.txt
```

The greeting is in `hello.txt`:

```
+----------------------------------------------------------+
|                                                          |
|               Hello from my Suska IV-B!                  |
|                                                          |
+----------------------------------------------------------+
```

At the next power-on, this appears after the start message (shortened), and the `init.txt` is then gone from the card:

```
<info>
ATMEGA-Version: 20250729
FPGA-Coretype: 07 30 (Suska-III/IV-B* FALCON WF68K30)
FPGA-Version: 20251224
<cat hello.txt>
Parameter: hello.txt
Para filename: hello.txt
+----------------------------------------------------------+
|                                                          |
|               Hello from my Suska IV-B!                  |
|                                                          |
+----------------------------------------------------------+
*** Suska-III-BF FPGA-Shell ***
BF fpga-shell:>
```

Tested on an IV-B with AVR firmware 20250729. The IV-B identifies itself as "Suska-III-BF FPGA-Shell". That is the name of the firmware it uses.

### Error messages at start-up

If the shell cannot open the `init.txt`, the start message contains something like:

```
Error: Unable to open:  fres=4
FPGA Default init-File (init.txt) failed
```

The shell still starts normally. The number after `fres` tells you what the reason was:

| `fres` | Meaning | What to do |
|---|---|---|
| 3 | card not ready | insert or reinsert the card |
| 4 | no `init.txt` on the card | nothing, if you do not want one |
| 13 | **no readable FAT file system** | format the card normally with FAT16/FAT32 |

<!-- Bildquelle: eigener Screenshot (minicom an einer Suska IV-B, Dezember 2026).
     Unten abgeschnitten, damit die leere Terminalfläche wegfällt. -->
<figure class="page-figure">
<img src="assets/images/fpga-shell-startmeldung.png" width="1200" height="417" loading="lazy" title="Start message of the FPGA shell with fres=13" alt="Terminal window with minicom at 38400 baud 8N1. The start message of the FPGA shell of a Suska IV-B shows the versions of the AVR firmware and FPGA core, followed by the lines Error: Unable to open: fres=13 and FPGA Default init-File (init.txt) failed. The prompt BF fpga-shell appears nevertheless, and the keyboard and mouse are detected.">
<figcaption>Start message with <code>fres=13</code>: the card in the AVR µSD slot had no readable FAT file system. · Screenshot: our own IV-B</figcaption>
</figure>

## Sources

* [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/006_firmware-userguide.md`
* Emails
* our own tests on an IV-B (December 2026): `init.txt`, error codes
