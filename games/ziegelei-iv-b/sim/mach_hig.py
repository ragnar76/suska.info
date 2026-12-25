#!/usr/bin/env python3
"""Erzeugt eine leere Highscore-Datei (512 Byte) fuer die Suska-Spiele.
Aufruf: mach_hig.py SPIELNAME datei.hig"""
import sys

def hig(name, rows=None):
    s = f"{name} (c) by suska.info"
    assert len(s) <= 30
    s = s.ljust(30) + "\r\n"
    for i in range(5):
        n, p = (rows or [("---", 0)] * 5)[i]
        s += f"{i + 1}  {n:3}  {p:06d}\r\n"
    s += "\r\nSuska-IV-B: SD-Karte mit FAT12, FAT16 oder FAT32,\r\n"
    s += "Datei ins Hauptverzeichnis. Sie muss 512 Byte gross\r\nbleiben, bitte nicht bearbeiten.\r\n"
    return (s.ljust(510) + "\r\n").encode("ascii")

if __name__ == "__main__":
    d = hig(sys.argv[1])
    assert len(d) == 512
    open(sys.argv[2], "wb").write(d)
