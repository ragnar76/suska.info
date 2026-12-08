Flashen der FPGA Konfiguartion mit Quartus
---
description: Flashen der FPGA Konfiguartion mit Quartus
status: 200
order: 30
os: quartus
---
<div class="alert alert-secondary text-center fw-bold" role="alert">
  Die Anleitung unten ist zwar vollständig aber muss noch ein bisschen ausgeschmückt und ausführlicher beschrieben werden.
</div>

## 1. Voraussetzungen

Bevor du loslegst, brauchst du:

* Einen USB-Blaster (oder kompatibles JTAG-Kabel)
* Eine installierte Version von Intel Quartus Prime
* Die Configware
* Und, natürlich, eine Suska ;)

#### Quartus herunterladen und installieren

1. Geh auf die offizielle Intel-Seite:
   [https://www.intel.com/content/www/us/en/software/programmable/quartus-prime/download.html](https://www.intel.com/content/www/us/en/software/programmable/quartus-prime/download.html)
2. Lade die passende Version herunter. **Welche, hängt vom Board ab:**

   | Board | FPGA | Quartus-Version |
   |---|---|---|
   | Suska III-C | Cyclone II (EP2C35) | **Quartus II 13.0** (SP1) Web Edition. Ab 13.1 wird das FPGA nicht mehr unterstützt. |
   | Suska III-B | Cyclone III (EP3C25) | Quartus II 13.0 (SP1) Web Edition |
   | Suska III-BF | Cyclone 10 LP (10CL120) | aktuelle Quartus Prime Lite (kostenlos) |
   | Suska IV-B | Cyclone 10 LP | aktuelle Quartus Prime Lite (kostenlos) |

   Wer beide Board-Generationen hat, installiert beide Versionen nebeneinander.
3. Installiere Quartus, je nach Version z. B. unter

   ```
   /opt/altera/13.0sp1  oder  /opt/altera/24.1
   ```
4. Achte darauf, dass die Programmer-Tools mitinstalliert werden (Programmer, USB-Blaster-Treiber).

<div class="alert alert-info" role="alert">
Zum reinen Austauschen eines Cores braucht man Quartus nicht unbedingt. Mit der <a href="?p=Dokumentation/fpga-shell">FPGA-Shell</a> schreibt man eine <code>.rbf</code>-Datei von der SD-Karte direkt in den Config-Flash (<code>as-write</code>). Das ist langsamer, aber einfacher.
</div>

## 2. USB-Blaster einrichten

#### Unter Linux

1. Stecke den USB-Blaster an.
2. Prüfe, ob er erkannt wird:

   ```bash
   lsusb | grep Altera
   ```

   Wenn du etwas wie `09fb:6001` siehst, ist alles gut.
3. Damit du keine Root-Rechte brauchst, leg am besten eine udev-Regel an:
   Datei `/etc/udev/rules.d/99-usb-blaster.rules`:
   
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
   
   <span class="fw-bolder">ACHTUNG!</span> Achte darauf dass die Regeln so wie oben jeweils in einer Zeile stehen.


   Danach folgende Befehle in ein Terminal eingeben:

   ```bash
   sudo udevadm control --reload-rules
   sudo udevadm trigger
   ```

#### Unter Windows

1. Stecke den USB-Blaster an.
2. Wenn er als „Unbekanntes Gerät“ erscheint:

   * Öffne den Geräte-Manager
   * Rechtsklick → Treiber aktualisieren
   * Auf dem Computer nach Treibersoftware suchen
   * Pfad angeben:

     ```
     <Quartus-Verzeichnis>\drivers\usb-blaster
     ```
3. Danach sollte er als Intel FPGA USB-Blaster angezeigt werden.

---

## 3. In Quartus den Programmer öffnen

1. Starte Quartus Prime.
2. Gehe oben im Menü auf **Tools → Programmer**.
3. Jetzt siehst du das Programmer-Fenster.
   Hier kannst du:

   * den USB-Blaster auswählen
   * den FPGA automatisch erkennen lassen
   * eine Datei (.sof / .pof) laden
   * und das FPGA programmieren

<div class="shadow-sm" style="padding: 20px;">
<img src="assets/images/quartus_main.png" class="img-fluid mx-auto d-block" alt="Das Hauptfenster von Quartus">
</div>

## Programmer einrichten
## 4. Den USB-Blaster im Programmer auswählen

1. Klicke auf **Hardware Setup...**
2. In der Liste sollte dein USB-Blaster oder USB-Blaster II stehen.
3. Wähle ihn aus und bestätige mit **Close**.
4. Klicke auf **Auto Detect**, um zu prüfen, ob dein FPGA erkannt wird.

Wenn kein Gerät auftaucht:

* Prüfe den USB-Blaster-Anschluss.
* Starte Quartus mit Administrator-Rechten (`sudo quartus &` auf Linux).

<img src="assets/images/quartus_prog_new.png" class="img-fluid mx-auto d-block" alt="Das Programmierfenster von Quartus">

<img src="assets/images/quartus_progger_hardware.png" class="img-fluid mx-auto d-block" alt="Die Hardwareeinstelleung des Programmiergeräts">

---

## 5. FPGA programmieren (Active Serial Programming)

Es gibt zwei Wege, die sich in **Stecker, Modus und Dateityp** unterscheiden:

| Datei | Stecker am Board | Modus im Programmer | Wirkung |
|---|---|---|---|
| `.pof` | Active Serial (III-C: ASISP X3) | **Active Serial Programming** | schreibt in den Config-Flash, bleibt dauerhaft |
| `.sof` | JTAG | **JTAG** | lädt direkt ins FPGA, weg nach dem Ausschalten |

Mit `.sof` über JTAG kann man einen Core gefahrlos testen, denn der Config-Flash bleibt unverändert.

So gehst du vor:

1. Den USB-Blaster an den passenden Stecker anschließen (siehe Tabelle).
2. Im Programmer den passenden **Mode** wählen.
3. Klicke auf **Add File...** und wähle die `.pof` bzw. `.sof` aus.
4. Setze den Haken bei **Program/Configure**. Ohne den Haken bleibt **Start** ausgegraut.
5. Drücke **Start**.

Nach dem Programmieren per Active Serial das Board einmal aus- und wieder einschalten.

<img src="assets/images/quartus_prog_chain.png" class="img-fluid mx-auto d-block" alt="Das Programmierfenster von Quartus">

Quartus zeigt dir dann:

* Erase
* Program
* Verify

Wenn alles klappt, steht am Ende **“Successful”** – dein FPGA ist programmiert.

---

## 6. Kurz-Zusammenfassung

| Schritt | Beschreibung                                     |
| ------- | ------------------------------------------------ |
| 1       | USB-Blaster anschließen und Treiber installieren |
| 2       | Quartus starten und Programmer öffnen            |
| 3       | Hardware Setup → USB-Blaster auswählen           |
| 4       | Auto Detect → FPGA erkennen                      |
| 5       | Modus wählen: Active Serial (`.pof`) oder JTAG (`.sof`) |
| 6       | Datei laden, Haken bei Program/Configure setzen  |
| 7       | Start drücken und warten                         |
