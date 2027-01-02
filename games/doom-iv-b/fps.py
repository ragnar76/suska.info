#!/usr/bin/env python3
"""Wertet die Bildrate aus, die Doom ueber UART_MFP ausgibt.

Aufruf: python3 fps.py doom-fps.csv
Gezaehlt werden nur Zeilen aus einem Level (Spalte mode: demo oder play).
Unvollstaendige Zeilen und andere Texte in der Datei werden uebergangen.
"""
import re, sys

LINE = re.compile(r'^(\d+);(E\dM\d|MAP\d\d);(demo|play);(\d+);(\d+\.\d);(\d+\.\d)$')
rows = {}
with open(sys.argv[1], errors='replace') as f:
    for line in f:
        m = LINE.match(line.strip())
        if m and float(m[5]) > 0:
            rows.setdefault((m[2], m[3]), []).append((int(m[4]), float(m[5]), float(m[6])))
if not rows:
    sys.exit('Keine Messwerte aus einem Level gefunden.')

def show(name, r):
    secs = sum(n / f for n, f, _ in r)
    low = sum(n / f for n, f, _ in r if f < 59)
    print(f'{name:<12}{secs:8.0f} s{sum(n for n, _, _ in r) / secs:10.1f}{min(f for _, f, _ in r):10.1f}{max(w for _, _, w in r):12.1f} ms{100 * low / secs:12.0f} %')

print(f'{"Level":<12}{"Dauer":>10}{"Mittel":>10}{"Minimum":>10}{"langs. Bild":>15}{"unter 59 fps":>14}')
for k, r in rows.items():
    show(' '.join(k), r)
if len(rows) > 1:
    show('gesamt', [x for r in rows.values() for x in r])
