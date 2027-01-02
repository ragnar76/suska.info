Suska IV-B Wi-Fi and Internet
---
description: Step by step: setting up the picoWifi in the Suska-IV-B, transferring files over Wi-Fi and going online with STinG or FreeMiNT
status: 200
order: 35
siehe: Suska_IV-B/zubehoer, Suska_IV-B/tipps, Suska_IV-B/anschluesse
hinweis: File transfer with the uIP tool has been tested on the Suska-IV-B. According to the howtos, STinG and FreeMiNT should work just as they do with any other Lightning USB, but we have not tried this on the Suska yet.
---
The Suska-IV-B connects to Wi-Fi with a **picoWifi**. This is a Raspberry Pi Pico W with the firmware [picoWifi by C. Zietz](https://github.com/czietz/picowifi), plugged onto the internal Micro-USB connector **Pico WIFI**. To the Atari it is a USB network device. That gives you three ways to get online:

| Way | Purpose | What you need |
|---|---|---|
| [uIP tool](#4-transferring-files-with-the-uip-tool) | exchange files between PC and Suska | just `C:\UIPWIFI.TOS`, which is on the SD card |
| [STinG](#5-going-online-with-sting) | internet under TOS: FTP, web, mail | STinG and the driver `USB_NET.STX` |
| [FreeMiNT](#6-going-online-with-freemint) | internet under MiNT | FreeMiNT with USB stack and `picowifi.xif` |

## 1. The module

* The ready-made [Wi-Fi module from Inventronik](?p=Suska_IV-B/zubehoer#wi-fi) is a Pico W. On request, Inventronik also installs the firmware, in which case you can skip step 2.
* If you build it yourself: buy a **Raspberry Pi Pico W**, **without** soldered pin headers, otherwise it will not lie flat on the connector. A Pico without the "W" has no Wi-Fi and will not work. The Pico W is confirmed to work on the Suska, the newer Pico 2 W has not been tried there yet.

## 2. Installing the firmware

You do this on any PC, not on the Suska:

1. Download the firmware `picowifi-pico_w.uf2` from the [picoWifi release page](https://github.com/czietz/picowifi/releases/tag/latest) (for a Pico 2 W: `picowifi-pico2_w.uf2`).
2. Hold down the **BOOTSEL** button on the Pico and connect it to the PC with a USB cable. It appears as a drive, like a USB stick.
3. Copy the `.uf2` file to this drive. The Pico restarts by itself and then shows up as the USB device *PicoWifi*.

Updates work the same way.

## 3. Storing the Wi-Fi credentials

There are two options. We recommend the first.

**Store them on the picoWifi (recommended):**

1. On the PC, start the Python script `wificred-store.py` from the [picoWifi repository](https://github.com/czietz/picowifi) (also available as `wificred-store.zip` on the release page). It asks for the Wi-Fi name and password and writes a file `wificred.uf2`.
2. Install `wificred.uf2` like the firmware: hold BOOTSEL, connect, copy the file.

The credentials are kept even after a firmware update. They can be deleted with `wificred-delete.uf2`.

**Store them on the Suska:** create a text file `C:\WIFICRED.CFG`. The first line contains the Wi-Fi name (SSID), the second the password, and nothing else, not even blank lines. The picoWifi supports WPA and WPA2.

Then plug the Pico flat onto the connector **Pico WIFI** and fix it with the supplied dowels (where the connector is located is described under [Connectors](?p=Suska_IV-B/anschluesse)).

## 4. Transferring files with the uIP tool

The USB drivers are already set up on the supplied SD card. They are adapted Lightning drivers that know all four ports of the USB chip, including the internal one for the picoWifi (see [Tips](?p=Suska_IV-B/tipps)).

1. Start the Suska and run `C:\UIPWIFI.TOS`.
2. Wait until the green LED on the picoWifi lights up. It is then connected to the Wi-Fi, and the program shows the IP address of the Suska, provided that the router assigns addresses automatically.
3. On the PC, open `http://<IP-of-the-Suska>` in a browser. Or connect with an FTP program, on Linux for example `pftp <IP-of-the-Suska>`, leave user and password empty, then `cd c`, `bin`, `put FILE`.
4. Quit with the space bar or Esc, **not** with Ctrl+C, which confuses the USB drivers.

If it does not work:

* `F2` in the uIP tool shows the status. The important line is *Wifi status*. If it alternates between *Connected* and *Authentication failed* when you press `F2` several times, the password is wrong.
* `F2` also shows the signal strength (RSSI): −40 to −50 dB is very good, −60 dB is fine, −80 dB is borderline.
* A faulty `C:\UIP.CFG` can interfere. If you have stored the credentials on the picoWifi, you do not need it and can delete it.
* The USB utility (`USBTOOL.ACC`, in the Atari menu on the desktop) shows whether the picoWifi is recognised as a USB device.

## 5. Going online with STinG

STinG is a network stack for TOS. Programs that run with it include the FTP program [Litchi](https://ptonthat.fr/litchi/) and the web browser CAB.

1. Install STinG as described in its documentation.
2. Copy the STinG driver for the picoWifi, `USB_NET.STX` from [czietz/usbsting](https://github.com/czietz/usbsting), to the `STING` folder.
3. In the `AUTO` folder, `STING.PRG` must be loaded **after** the USB drivers.
4. In the CPX *STinG Port Setup*, select and activate the interface **USBether**. Give it a fixed IP address from your home network and the netmask, for example `192.168.178.50` and `255.255.255.0`. STinG cannot get an address from the router automatically.
5. In the CPX *STinG Protocols*, enter a DNS server under *Resolver*, usually the address of the router.
6. In `STING\ROUTE.TAB`, enter the route to your home network and the router as the gateway. The columns are network, netmask, interface and gateway, separated by tabs. With a router at `192.168.178.1`:

   ```
   192.168.178.0	255.255.255.0	USBether	0.0.0.0
   0.0.0.0	0.0.0.0	USBether	192.168.178.1
   ```

7. For more speed, lower the value *Delay* to 10 in the CPX *STinG Internals*.
8. Replace the TCP driver `TCP.STX` with the [corrected version](https://www.chzsoft.de/storage/TCP.STX), otherwise connections to some servers will fail.

Today, most websites can only be reached via an encrypted connection (HTTPS). The old Atari browsers have a hard time with that, FTP and simple pages work better.

## 6. Going online with FreeMiNT

For FreeMiNT, **turn off the MMU** (config switch 8 to On), see [Tips](?p=Suska_IV-B/tipps#freemint).

1. Load MiNT's USB stack (`usb.km`, the driver for the USB chip and `eth.udd`, all via `loader.prg`). For the Suska, use the adapted drivers from [umatthe/freemint (branch USB1164)](https://github.com/umatthe/freemint/tree/USB1164), the normal Lightning drivers do not know the internal port.
2. Copy `picowifi.xif` from the [FreeMiNT snapshots](https://freemint.github.io/#snapshots) to the other `.xif` files of your MiNT installation. The interface is then called `pwi0`.
3. Set the address and gateway, for example:

   ```
   ifconfig pwi0 addr 192.168.178.50 up
   route add default pwi0 gw 192.168.178.1
   ```

   Both lines can go into `mint.cnf`, **after** the line with `loader.prg`.
4. Enter the DNS server in `/etc/resolv.conf` (on FAT: `resolv.con`): `nameserver 192.168.178.1`.

Here too, the LED on the picoWifi lights up as soon as it is connected to the Wi-Fi. The MiNT driver additionally looks for credentials in `/etc/wificred.cfg`.

## Sources

* [czietz/picowifi](https://github.com/czietz/picowifi): `README.md` (firmware, credentials, uIP tool, STinG, MiNTNet)
* [{SUSKA4}](https://github.com/{SUSKA4}): `Documents/015_howto-wifi.md`, `014_howto-usb-subsystem.md`
* Emails from 2025 about setting up the picoWifi on the IV-B
