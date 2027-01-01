# Spiele für die Suska-IV-B

Eigene FPGA-Cores, die die Suska-IV-B für eine Weile in eine Spielkonsole verwandeln. Sie brauchen nichts vom Suska-Core und werden per JTAG als `.sof` geladen. Damit landen sie nur im FPGA, nach dem Aus- und Einschalten startet die Suska wieder normal als Atari.

| Spiel | Ordner | Steuerung |
|---|---|---|
| Pong, gegen den Computer | [pong-iv-b](pong-iv-b) | Tastatur, Joystick, Driving Controller |
| Ziegelei, ein Mauerbrecher | [ziegelei-iv-b](ziegelei-iv-b) | Tastatur, Joystick, Driving Controller |
| Himmelswacht, Raketenabwehr | [himmelswacht-iv-b](himmelswacht-iv-b) | Maus, Tastatur, Joystick, Driving Controller |
| Grenzflug, seitlich scrollendes Ballerspiel | [grenzflug-iv-b](grenzflug-iv-b) | Tastatur, Joystick, Driving Controller |
| Lindwurm, Schießspiel gegen einen Wurm | [lindwurm-iv-b](lindwurm-iv-b) | Maus, Tastatur, Joystick, Driving Controller |
| Spinnennetz, Schießspiel im Netz | [spinnennetz-iv-b](spinnennetz-iv-b) | Driving Controller, Maus, Tastatur, Joystick |
| Doom, Portierung des GPL-Quellcodes auf einen eigenen RISC-V-Rechner | [doom-iv-b](doom-iv-b) | Tastatur, Maus, Joystick |

Doom braucht zusätzlich eine SD-Karte mit `DOOM.BIN` und einer WAD-Datei. Die anderen Spiele haben ein Titelbild, eine Vorführung, wenn eine Weile niemand spielt, und „GAME OVER“ am Ende. Die `.sof`-Dateien sind für die IV-BH (HDMI) übersetzt, mit Quartus Prime Lite 24.1. Beschreibungen mit Screenshots stehen auf [suska.info](https://suska.info/) unter „Games“.
