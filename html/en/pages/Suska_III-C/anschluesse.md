Suska III-C Connectors
---
description: All connectors, buttons, LEDs, switches and solder jumpers of the Suska-III-C
status: 200
order: 20
---
The Suska-III-C has almost all the interfaces of an ST/STE and quite a few more. The X numbers are printed on the board next to the connectors. The complete pinouts of the large connectors (ACSI, SCSI, extension, ROM port etc.) are in the appendix of the *Suska-III-C user manual* (Rev. 1.4, Inventronik).

## Front

| Connector | Notes |
|---|---|
| Line-out, line-in, CD-in, microphone (jacks) | AC97 codec CS4299 |
| S/P-DIF in / out | optical |
| CF card | the Atari's **hard disk**, as an IDE drive; with cable select **slave** |
| SD card (X41) | on the underside of the board, connected to the SDC AVR: only for the [FPGA shell](?p=Dokumentation/fpga-shell) (flashing cores and TOS, `init.txt`) |
| USB | |
| RJ45 serial | serial port (pin 1 = left, seen from the front) |
| LEDs | see below |

## Left side

| Connector | Notes |
|---|---|
| MIDI-In (X20), MIDI-Out (X21) | |
| Joyport 1 (X26), Joyport 2 (X25) | STE-compatible (15-pin) |

## Right side

| Connector | Notes |
|---|---|
| ROM port / cartridge (X28) | industrial connector (Samtec TML-120RA), the original connector is no longer available |
| Power (X48) | power supply |
| Atari keyboard (X23) | for original Atari keyboards |
| Ethernet (X34) | |
| PS/2 mouse (X37, green), PS/2 keyboard (X40, purple) | |

## Rear

| Connector | Notes |
|---|---|
| ACSI (X4) | via level shifters 3.3 V ↔ 5 V |
| SCSI (X5) | with level shifters and electronic termination |
| Atari monitor (X9) | 13-pin, as on the ST, incl. audio on pin 1 |
| VGA (X8) | for modern monitors |
| Floppy (X29) | **15-pin D-sub in HD format** |
| Printer (X30) | |
| RS232 (X31) | |

## On the board

| Connector | Notes |
|---|---|
| IDE (X7) | e.g. a 2.5″ hard disk, keep the cable as short as possible; with cable select **master** |
| Extension (X27) | like the Mega ST bus, but with 1.27 mm pitch (Samtec TML-132) |
| Speaker (X17) | pin 1 audio (towards the middle of the board), pin 2 GND |
| GPO (X18) | pin 1 GPO, pin 2 GND |
| ROM selects (X22) | pins 1–7 = ROM0n–ROM6n, pin 8 = GND; pin 1 is right next to the extension port |
| I2C (X2) | pin 1 SDA, pin 3 SCL |
| ALARM (X32) | clock: interrupt – GND – alarm (from the front, left to right) |
| AUX1 (X24), AUX2 (X33), AUX3 (X36) | expansion connectors with system-specific signals |
| LCD (X44) | simple mono LCDs as in the ST Book/Stacy, 640×400 |
| AUX-USB (X45) | pins 1/2 = IC39 PA2/PA3, pin 3 GND |

### Programming and debug connectors

| Connector | Purpose |
|---|---|
| ISP_SDC (X42) | ISP of the SDC AVR (IC37), this is where the FPGA shell is flashed |
| SDC_DEBUG (X43) | UART of the FPGA shell: pin 1 TxD, pin 2 RxD, pin 3 GND, e.g. for the [download adapter](?p=Suska_III-C/zubehoer#download-adapter) |
| ISP_SYSCTRL (X46) | ISP of the system controller (IC39) |
| SYSCTRL_DEBUG (X47) | UART of the system controller: pin 1 TxD, pin 2 RxD, pin 3 GND |
| ISP_PS2 (X38) | ISP of the PS/2 controller (IC36) |
| PS2_DEBUG (X39) | UART of the PS/2 controller |
| ASISP (X3) | Active Serial for ByteBlaster/USB-Blaster (`.pof`) |
| JTAG | to the left of ASISP (`.sof`) |

Watch out for pin 1 on the ISP cable (red wire). How to flash is described under [Flashing the Suska III-C](?p=Suska_III-C/flashen).

## Buttons

| Button | Function |
|---|---|
| SW7 (bottom left) | short press: switch on or system reset; hold for about 3 s: switch off |
| SW8 (top right) | reset of the FPGA, also used for the old bootloader. Not needed in normal operation. |
| SW5, SW6 | unused, on the PS/2 controller (intended e.g. for LCD contrast) |

## LEDs

Seen from the front: 1 = bottom left, 2 = top left, 3 = second from the left at the bottom, and so on.

| LED | Meaning |
|---|---|
| 1 | CF card access |
| 2 | 2.5″ hard disk access |
| 3 | error in the FPGA PLLs (fatal system error) |
| 4 | SD card access |
| 5 | PS/2 keyboard: Caps Lock |
| 6 | PS/2 mouse detected |
| 7 | ready for operation |
| 8 | bootloader |
| 9 | Ethernet active |
| 10 | Ethernet link |

## Switches

| Switch | Function |
|---|---|
| SW1 FLASH_OFFSET | switches 2–4 select one of the 8 TOS slots, switch 1 is unused |
| SW2 SCSI_ID | switches 1–3: SCSI ID of the host controller (binary, 1 = MSB), switch 4: PS/2 function |
| SW3 MST_Config | like the DIP switch of the Mega STE; only switch 7 is read by newer TOS versions (HD floppy) |
| SW4 SYS-Config | system settings, assignment depends on the core, see [Tips](?p=Suska_III-C/tipps) |

## Solder jumpers

| Jumper | Function | Factory setting |
|---|---|---|
| SJ1, SJ2 | CTS/DCD of the MIDI ACIA to ground | closed |
| SJ3–SJ8 | colour depth: 1-2 = 4 bits per colour (STE), otherwise 6 bits (needs a matching core) | 1-2 |
| SJ9 | clock of the SDC AVR from the FPGA (`SDC_AVR_CLK`) | closed if the FPGA shell is installed |

Only change solder jumpers when the board is switched off and disconnected from power.
