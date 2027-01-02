Creating TOS images
---
description: Where to get TOS and EmuTOS images, how to pad them to 512 KB and how to combine them into a TOS collection
status: 200
order: 35
os: linux
siehe: Suska_III-B/flashen, Suska_III-C/flashen, Suska_IV-B/flashen, Dokumentation/allgemeine_tipps
---
Every Suska has its own flash chip for the operating system, divided into **slots of 512 KB each**. The config switches select which slot boots. This page shows how to prepare the images for it. The flashing itself is described on the pages for each board.

| Board | TOS flash | How it is flashed |
|---|---|---|
| III-C | 4 MB, 8 slots | each image individually into its slot, see [Flashing the III-C](?p=Suska_III-C/flashen#5-flashing-tos) |
| III-B | 8 MB, 16 slots | always the whole collection, see [Flashing the III-B](?p=Suska_III-B/flashen#4-flashing-tos) |
| IV-B | 8 MB, 16 slots | whole collection or a single slot, see [Flashing the IV-B](?p=Suska_IV-B/flashen#4-flashing-tos) |

The images are used as they are. Byte swapping, as with some emulators or EPROM programmers, is not needed.

## 1. Getting the images

* **EmuTOS:** free of charge and open source. Download the **512 KB variant** (`emutos-512k-…zip`) from [emutos.sourceforge.io](https://emutos.sourceforge.io/). It is already exactly 512 KB.
* **EmuTOS for the IV-B:** Here it is better to use the adapted version `etoscurr.img`, see [EmuTOS for the IV-B](#emutos-for-the-iv-b) below.
* **Original TOS:** Atari TOS is still protected by copyright. It is best to read it out from your own Atari.
* **Ready-made collections:** The III-B data CD and the suska4 repository contain ready-made collections, e.g. `r-b4dbg.img` for the IV-B.
* **TOS 4.04 for the IV-B** has to be patched first, with [TOSPATCH by Markus Heiden](https://www.markusheiden.de/atari/tospatch.html). TOSPATCH and the matching patch file `404_BF.FIL` are on the SD card of the IV-B, see [IV-B Tips](?p=Suska_IV-B/tipps).

### EmuTOS for the IV-B

The III-B and III-C run the normal EmuTOS from the EmuTOS website. It also runs on the IV-B, but **slowly**: the IV-B has 48 MB of ALTRAM, and in that case the normal EmuTOS turns off the Blitter, because an original Blitter can only handle 24-bit addresses. The Blitter of the Suska can handle 32 bits. That is why there is an adapted EmuTOS for the IV-B.

It is available **ready-made** in the folder [`Tos/` of umatthe/suska4](https://github.com/umatthe/suska4/tree/main/Tos), each file exactly 512 KB:

| File | Purpose |
|---|---|
| `etoscurr.img` | the normal EmuTOS for the IV-B, with Blitter and ALTRAM. **This is the right choice.** |
| `etosdebug.img` | like `etoscurr`, but also prints messages on the serial port (MFP, 38400 baud, 8N1) |
| `etoscli.img` | EmuTOS with command line, on HDMI and serial (MFP, 38400 baud, 8N1) |
| `testtos.img` | `etoscurr` adapted for 800 × 480 pixels, for trying out with `TESTTOS.PRG` |

So if you want to fill 16 slots with the same EmuTOS, for example, use `etoscurr.img`.

You only need to **build it yourself** if you want a newer version. The sources with the Blitter patch are in the branch `suska` of [umatthe/emutos-suska](https://github.com/umatthe/emutos-suska/tree/suska). There is a ready-made template `localconf.h.*` for each variant. You build with a 68k cross compiler, as described in the EmuTOS documentation (`doc/` in the repository):

```
git clone -b suska https://github.com/umatthe/emutos-suska.git
cd emutos-suska
ln -sf localconf.h.cur localconf.h
make 512 UNIQUE=de
```

The result is `etos512de.img`, exactly 512 KB. It corresponds to `etoscurr.img`. `localconf.h.dbg` gives you the debug version, `localconf.h.cli` the version with command line, and `localconf.h.etos` an EmuTOS without the Suska changes. Instead of `make 512`, `make prg` builds an `emutos.prg`, which you can start from the desktop and so try out without flashing. The script `makeall` in the repository builds all variants at once.

If you write your own `localconf.h`, you need at least these lines:

```
#define SUSKA 1
#define UMA 1
#define CONF_WITH_SCSI 0
#define CONF_WITH_SCSI_DRIVER 1
```

`UNIQUE=de` builds the German version, other country codes are listed in the EmuTOS documentation.

## 2. Padding to 512 KB

Each image must fill exactly one slot, i.e. be **512 KB = 524288 bytes** in size. Smaller images are padded with zeros at the end:

| Image | Size | Padding |
|---|---|---|
| TOS 1.x | 192 KB | append 320 KB of zeros |
| TOS 2.x, 3.x | 256 KB | append 256 KB of zeros |
| TOS 4.x | 512 KB | fits as it is |
| EmuTOS 512k | 512 KB | fits as it is |

On Linux you can do this with `truncate`. It appends zeros until the given size is reached:

```
cp tos104de.img tos104de-512k.img
truncate -s 512K tos104de-512k.img
```

For empty slots you need an empty 512 KB file ("leer" is German for "empty"):

```
truncate -s 512K leer512k.img
```

Check that everything is right:

```
ls -l *.img
```

Every file must be `524288` bytes in size.

## 3. Assembling a collection (III-B and IV-B)

A collection is a single file with **16 images one after the other**, exactly 8 MB in total. The first image ends up in slot 0, the last in slot 15. Fill missing slots with `leer512k.img`.

```
cat leer512k.img leer512k.img tos162de.img tos162uk.img tos206de.img tos206uk.img \
    tos306bf.img tos404bf.img etos140.img tos404bf-68k30l.img leer512k.img \
    leer512k.img leer512k.img etoscurr.img etosdebug.img etoscli.img > my-collection.img
```

This is the layout of the standard collection `r-b4.img` of the IV-B. The size must then be exactly **8388608 bytes**:

```
ls -l my-collection.img
```

Which switch setting selects which slot is described on the board pages. The switches select the slot in **binary**, so slot 0 is not necessarily "all switches off". It is best to write down the layout of your own collection.

Not all images run on the III-B: TOS 4.04 needs a Falcon core, and the FPGA of the III-B is too small for that.

## 4. Single images (III-C and IV-B)

* **III-C:** There is no collection here. You select the slot with switches SW1 2–4 and write the image into it with `f-write 0 <file>`. It does not matter which TOS is in which slot, since you select it with the switches anyway.
* **IV-B:** From core 20260409 on, with current AVR firmware, a single slot can be replaced with `f-erase <slot>` and `f-write <slot> <file>`.

## 5. Trying it out first

You can test a new TOS without touching the flash, see [Shadow TOS](?p=Dokumentation/allgemeine_tipps#shadow-tos-trying-tos-without-flashing).

## Sources

* [umatthe/suska4](https://github.com/umatthe/suska4): `Tos/README.md`, `Documents/008_mkrom-b4.md`, `Documents/009_howto-emutos.md`, `Documents/010_howto-patch-tos404.md`
* [umatthe/emutos-suska](https://github.com/umatthe/emutos-suska/tree/suska), branch `suska`: `localconf.h.cur`, `.dbg`, `.cli`, `.etos`, `makeall`
* Suska-III-B data CD (January 2022): `tos_suska-iii-b_bf.txt`
