Flashing the FPGA configuration with Quartus
---
description: Flashing the FPGA configuration with Quartus
status: 200
order: 30
os: quartus
hinweis: This guide is complete, but still needs to be fleshed out and described in more detail.
---
## 1. Requirements

Before you start, you need:

* A USB-Blaster (or compatible JTAG cable)
* An installed version of Intel Quartus Prime
* The configware
* And, of course, a Suska ;)

#### Downloading and installing Quartus

1. Go to the official Intel page:
   [https://www.intel.com/content/www/us/en/software/programmable/quartus-prime/download.html](https://www.intel.com/content/www/us/en/software/programmable/quartus-prime/download.html)
2. Download the right version. **Which one depends on the board:**

   | Board | FPGA | Quartus version |
   |---|---|---|
   | Suska III-C | Cyclone II (EP2C35) | **Quartus II 13.0** (SP1) Web Edition. From 13.1 on, the FPGA is no longer supported. |
   | Suska III-B | Cyclone III (EP3C25) | Quartus II 13.0 (SP1) Web Edition |
   | Suska IV-B | Cyclone 10 LP | current Quartus Prime Lite (free of charge) |

   If you have both generations of boards, install both versions side by side.
3. Install Quartus, depending on the version e.g. under

   ```
   /opt/altera/13.0sp1  or  /opt/altera/24.1
   ```
4. Make sure that the programmer tools are installed as well (Programmer, USB-Blaster driver).

<div class="alert alert-info" role="alert">
You do not necessarily need Quartus just to swap a core. With the <a href="?p=Dokumentation/fpga-shell">FPGA shell</a>, you write an <code>.rbf</code> file from the SD card directly to the config flash (<code>as-write</code>). That is slower, but easier.
</div>

## 2. Setting up the USB-Blaster

#### On Linux

1. Plug in the USB-Blaster.
2. Check whether it is detected:

   ```bash
   lsusb | grep Altera
   ```

   If you see something like `09fb:6001`, all is well.
3. So that you do not need root privileges, it is best to create a udev rule:
   file `/etc/udev/rules.d/99-usb-blaster.rules`:
   
   ```
   # File: /etc/udev/rules.d/99-usb-blaster.rules
   # Udev rule for the Altera/Intel USB-Blaster.
   # Ensures the device is readable and writable by all users (or by the 'plugdev' group),
   # allowing programming tools to access it without requiring root privileges.
   
   # USB-Blaster 
   SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="09fb", ATTRS{idProduct}=="6001", MODE="0666", SYMLINK+="usbblaster/%k"
   SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="09fb", ATTRS{idProduct}=="6002", MODE="0666", SYMLINK+="usbblaster/%k"
   SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="09fb", ATTRS{idProduct}=="6003", MODE="0666", SYMLINK+="usbblaster/%k"
   
   # USB-Blaster II
   SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="09fb", ATTRS{idProduct}=="6010", MODE="0666", SYMLINK+="usbblaster2/%k"
   SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="09fb", ATTRS{idProduct}=="6810", MODE="0666", SYMLINK+="usbblaster2/%k"
   ```
   
   <span class="fw-bolder">WARNING!</span> Make sure that each of the rules above is on a single line.


   Then enter the following commands in a terminal:

   ```bash
   sudo udevadm control --reload-rules
   sudo udevadm trigger
   ```

#### On Windows

1. Plug in the USB-Blaster.
2. If it shows up as an "Unknown device":

   * Open the Device Manager
   * Right-click → Update driver
   * Browse the computer for driver software
   * Enter the path:

     ```
     <Quartus directory>\drivers\usb-blaster
     ```
3. It should then be shown as Intel FPGA USB-Blaster.

---

## 3. Opening the Programmer in Quartus

1. Start Quartus Prime.
2. In the menu at the top, go to **Tools → Programmer**.
3. You now see the Programmer window.
   Here you can:

   * select the USB-Blaster
   * have the FPGA detected automatically
   * load a file (.sof / .pof)
   * and program the FPGA

<div class="shadow-sm" style="padding: 20px;">
<img src="assets/images/quartus_main.png" class="img-fluid mx-auto d-block" alt="The main window of Quartus">
</div>

## Setting up the Programmer
## 4. Selecting the USB-Blaster in the Programmer

1. Click on **Hardware Setup...**
2. The list should contain your USB-Blaster or USB-Blaster II.
3. Select it and confirm with **Close**.
4. Click on **Auto Detect** to check whether your FPGA is detected.

If no device shows up:

* Check the connection of the USB-Blaster.
* Start Quartus with administrator rights (`sudo quartus &` on Linux).

<img src="assets/images/quartus_prog_new.png" class="img-fluid mx-auto d-block" alt="The Programmer window of Quartus">

<img src="assets/images/quartus_progger_hardware.png" class="img-fluid mx-auto d-block" alt="The hardware settings of the Programmer">

---

## 5. Programming the FPGA (Active Serial Programming)

There are two ways, which differ in **connector, mode and file type**:

| File | Connector on the board | Mode in the Programmer | Effect |
|---|---|---|---|
| `.pof` | Active Serial (III-C: ASISP X3) | **Active Serial Programming** | writes to the config flash, stays permanently |
| `.sof` | JTAG | **JTAG** | loads directly into the FPGA, gone after switching off |

With a `.sof` via JTAG you can test a core without risk, because the config flash stays unchanged.

Here is how to proceed:

1. Connect the USB-Blaster to the right connector (see table).
2. Select the matching **Mode** in the Programmer.
3. Click on **Add File...** and select the `.pof` or `.sof`.
4. Tick **Program/Configure**. Without the tick, **Start** stays greyed out.
5. Press **Start**.

After programming via Active Serial, switch the board off and on again once.

<img src="assets/images/quartus_prog_chain.png" class="img-fluid mx-auto d-block" alt="The Programmer window of Quartus">

Quartus then shows you:

* Erase
* Program
* Verify

If everything works, it says **"Successful"** at the end – your FPGA is programmed.

---

## 6. Quick summary

| Step | Description |
| ---- | ----------- |
| 1 | Connect the USB-Blaster and install the driver |
| 2 | Start Quartus and open the Programmer |
| 3 | Hardware Setup → select the USB-Blaster |
| 4 | Auto Detect → detect the FPGA |
| 5 | Select the mode: Active Serial (`.pof`) or JTAG (`.sof`) |
| 6 | Load the file, tick Program/Configure |
| 7 | Press Start and wait |
