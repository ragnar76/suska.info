#!/usr/bin/env python3
"""Testet die Bestenliste im ganzen Spiel (GHDL, mkfs.fat, mtools).
Aufruf: test_hiscore.py arbeitsordner [neu]
Mit "neu" fehlt die Datei auf der Karte und muss angelegt werden."""
import os, re, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mach_hig import hig
NAME, DATEI = "HIMMELSWACHT", "HIMMELSW.HIG"
NEU = "neu" in sys.argv[2:]
W = os.path.abspath(sys.argv[1]); os.makedirs(W, exist_ok=True)
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENV = dict(os.environ, PATH=os.environ["PATH"] + ":/usr/sbin:/sbin")
def run(*a): return subprocess.run(a, check=True, capture_output=True, text=True, env=ENV, cwd=W).stdout
rows = [("---", 0)] * 5 if NEU else [("ZZZ", 5000), ("ABC", 50), ("XY ", 20), ("---", 0), ("---", 0)]
img = f"{W}/k.img"
for f in (img, f"{W}/k.txt.out"):
    if os.path.exists(f): os.remove(f)
with open(img, "wb") as f: f.truncate(32 << 20)
run("mkfs.fat", "-F16", img)
if not NEU:
    open(f"{W}/k.hig", "wb").write(hig(NAME, rows))
    run("mcopy", "-i", img, "k.hig", "::/" + DATEI)
d = open(img, "rb").read()
with open(f"{W}/k.txt", "w") as o:
    for i in range(0, len(d), 512):
        if any(d[i:i + 512]): o.write(f"{i // 512} " + " ".join(map(str, d[i:i + 512])) + "\n")
src = ["sim/pll_25m_sim.vhd", "rtl/text_overlay.vhd", "rtl/font_pkg.vhd", "rtl/secrets.vhd", "rtl/credits.vhd", "rtl/serial_div.vhd", "rtl/ikbd.vhd", "rtl/drive_input.vhd", "rtl/sky_sound.vhd", 
       "rtl/sd_file.vhd", "rtl/hiscore.vhd", "rtl/hs_step.vhd", "rtl/himmelswacht_iv_b.vhd",
       "sim/sd_card_sim.vhd", "sim/tb_hiscore.vhd"]
r = subprocess.run(["ghdl", "-a", "--std=08", f"--workdir={W}"] + [f"{R}/{s}" for s in src], capture_output=True, text=True)
if r.returncode: sys.exit(r.stderr)
run("ghdl", "-e", "--std=08", f"--workdir={W}", "tb_hiscore")
subprocess.run(["ghdl", "-r", "--std=08", f"--workdir={W}", "tb_hiscore", "-gIMG=k.txt", f"-gNEU={str(NEU).lower()}", "--stop-time=6000ms"],
               cwd=W, stdout=open(f"{W}/log", "w"), stderr=subprocess.STDOUT)
log = open(f"{W}/log").read()
print("\n".join(l.split("vhd:")[-1] for l in log.splitlines() if "metavalue" not in l and l.strip()))
with open(img, "r+b") as f:
    for l in open(f"{W}/k.txt.out"):
        v = list(map(int, l.split())); f.seek(v[0] * 512); f.write(bytes(v[1:]))
got = subprocess.run(["mtype", "-i", img, "::/" + DATEI], check=True, capture_output=True, env=ENV).stdout
print(got.decode("latin1"))
p = int(re.search(r"PUNKTE (\d+)", log)[1])
neu = [m for m in re.findall(r"\d  (...)  (\d{6})", got.decode("latin1")) if (m[0], int(m[1])) not in rows]
want = sorted(rows + [(neu[0][0], p)], key=lambda x: -x[1])[:5] if len(neu) == 1 else None
fsck = subprocess.run(["fsck.fat", "-n", img], capture_output=True, text=True, env=ENV)
ok = "error)" not in log and "fertig" in log and want and neu[0][0] != "AAA" and got == hig(NAME, want) and fsck.returncode == 0
print("ok" if ok else "FEHLER"); sys.exit(not ok)
