#!/usr/bin/env python3
"""Testet SD_FILE gegen echte FAT-Abbilder (mkfs.fat, mtools, sfdisk, GHDL).
Aufruf: test_sd.py arbeitsordner"""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mach_hig import hig
W = os.path.abspath(sys.argv[1]); os.makedirs(W, exist_ok=True)
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENV = dict(os.environ, PATH=os.environ["PATH"] + ":/usr/sbin:/sbin", MTOOLS_SKIP_CHECK="1")
def run(*a, **k): return subprocess.run(a, check=True, capture_output=True, text=True, env=ENV, cwd=W, **k).stdout
# Name, MB, Partitionstyp (None = ohne), mkfs-Optionen, Kartentyp, erwarteter Status, Extras
T = [("fat12_sdsc1", 8, None, "-F12 -s8", 0, 2, {}),
     ("fat12_mbr", 8, "1", "-F12 -s4", 1, 2, {}),
     ("fat16_mbr", 64, "6", "-F16 -s4", 1, 2, {"fill": 60}),
     ("fat16_sdhc", 128, "e", "-F16 -s8", 2, 2, {"wrfail": 1}),
     ("fat32_mbr", 512, "c", "-F32 -s8", 2, 2, {"fill": 12}),
     ("fat32_kette", 64, "b", "-F32 -s1", 2, 2, {"fill": 90}),
     ("fat32_ohne_mbr", 512, None, "-F32 -s8", 2, 2, {}),
     # Datei fehlt: wird angelegt
     ("neu_fat12", 8, None, "-F12 -s8", 0, 6, {"nofile": 1}),
     ("neu_fat12_mbr", 8, "1", "-F12 -s4", 1, 6, {"nofile": 1, "fill": 20}),
     ("neu_fat12_grenze", 8, "1", "-F12 -s4", 2, 6, {"nofile": 1, "big": 339 * 2048}),  # naechster Eintrag geht ueber die Sektorgrenze
     ("neu_fat12_ungerade", 8, "1", "-F12 -s4", 2, 6, {"nofile": 1, "big": 2048}),
     ("neu_fat16", 64, "6", "-F16 -s4", 1, 6, {"nofile": 1, "fill": 60}),
     ("neu_fat16_wrfail", 128, "e", "-F16 -s8", 2, 6, {"nofile": 1, "wrfail": 2, "lost": 1}),
     ("neu_fat16_1fat", 64, "6", "-F16 -s4 -f1", 2, 6, {"nofile": 1, "big": 900 * 2048}),
     ("neu_fat32", 512, "c", "-F32 -s8", 2, 6, {"nofile": 1}),
     ("neu_fat32_kette", 64, "c", "-F32 -s1", 2, 6, {"nofile": 1, "fill": 40}),
     ("neu_fat32_spaet", 64, None, "-F32 -s1", 1, 6, {"nofile": 1, "big": 20000 * 512}),
     ("neu_voll", 8, "1", "-F12 -s4", 2, 6, {"nofile": 1, "full": 1, "exp2": 7}),
     ("neu_verz_voll", 8, "1", "-F12 -s4 -r16", 2, 7, {"nofile": 1, "short": 600}),
     # nichts schreiben
     ("falsche_groesse", 64, "6", "-F16 -s4", 2, 3, {"size": 600}),
     ("verz_gleicher_name", 64, "6", "-F16 -s4", 2, 3, {"nofile": 1, "dir": 1}),
     ("nur_lesen", 64, "6", "-F16 -s4", 2, 3, {"ro": 1}),
     ("exfat_typ", 64, "7", "-F32 -s1", 2, 8, {}),
     ("leere_karte", 8, None, None, 2, 8, {}),
     ("schreibschutz", 64, "6", "-F16 -s4", 2, 5, {"wp": 1}),
     ("neu_schreibschutz", 64, "6", "-F16 -s4", 2, 5, {"wp": 1, "nofile": 1})]
def one(t):
    name, mb, part, mk, ct, exp, x = t
    img = f"{W}/{name}.img"
    if os.path.exists(img): os.remove(img)
    with open(img, "wb") as f: f.truncate(mb << 20)
    off = 0
    if part:
        run("sfdisk", "-q", img, input=f"label: dos\n2048,,{part}\n"); off = 2048
    drv = f"{img}@@{off * 512}"
    if mk:
        run("mkfs.fat", *mk.split(), "--offset", str(off), "-n", "SPIELE", img, *([str((mb << 10) - off // 2)]))
        for i in range(x.get("fill", 0)):
            p = f"{W}/{name}.f"; open(p, "w").write(str(i))
            run("mcopy", "-i", drv, p, f"::/Lange Datei Nummer {i}.txt")
        for i in range(0, x.get("fill", 0), 3): run("mdel", "-i", drv, f"::/Lange Datei Nummer {i}.txt")
        for i in range(x.get("short", 0)):
            open(f"{W}/{name}.f", "w").write("x"); 
            try: run("mcopy", "-D", "s", "-i", drv, f"{W}/{name}.f", f"::/F{i}.TXT")
            except subprocess.CalledProcessError: break
        else: assert not x.get("short"), "Verzeichnis nicht voll"
        if x.get("big") or x.get("full"):
            n = x.get("big", 0)
            if x.get("full"): n = int([l for l in run("mdir", "-i", drv, "::/").splitlines() if "free" in l][0].replace("bytes free", "").replace(" ", ""))
            with open(f"{W}/{name}.f", "wb") as f: f.truncate(n)
            run("mcopy", "-i", drv, f"{W}/{name}.f", "::/GROSS.BIN")
        if x.get("dir"): run("mmd", "-i", drv, "::/SPINNENN.HIG")
        if not x.get("nofile"):
            open(f"{W}/{name}.hig", "wb").write((hig("SPINNENNETZ") + b" " * 200)[:x.get("size", 512)])
            run("mcopy", "-i", drv, f"{W}/{name}.hig", "::/spinnenn.hig")
            if x.get("ro"): run("mattrib", "-i", drv, "+r", "::/SPINNENN.HIG")
        before = run("mdir", "-i", drv, "-b", "::/").split()
        sums = {p: subprocess.run(["mtype", "-i", drv, p], capture_output=True, env=ENV).stdout for p in ("::/GROSS.BIN",) if x.get("big")}
    # belegte Sektoren als Text
    with open(img, "rb") as f, open(f"{W}/{name}.txt", "w") as o:
        s = 0; z = bytes(512); n = 0
        while (d := f.read(1 << 20)):
            if any(d):
                for i in range(0, len(d), 512):
                    if d[i:i + 512] != z: o.write(f"{s + i // 512} " + " ".join(map(str, d[i:i + 512])) + "\n"); n += 1
            s += len(d) // 512
    assert n <= 1000, (name, n)
    if os.path.exists(f"{W}/{name}.txt.out"): os.remove(f"{W}/{name}.txt.out")
    r = subprocess.run(["ghdl", "-r", "--std=08", f"--workdir={W}", "tb_sd_file", f"-gIMG={name}.txt", f"-gCTYPE={ct}",
                        f"-gEXPECT={exp}", f"-gEXPECT2={x.get('exp2', 2)}", f"-gWR_FAILS={x.get('wrfail', 0)}", f"-gWP={x.get('wp', 0)}"], cwd=W, capture_output=True, text=True)
    log = r.stdout + r.stderr
    ok = "fertig" in log and "error)" not in log
    msg = ""
    if (exp == 2 or exp == 6 and x.get("exp2", 2) == 2) and ok:
        # geschriebene Sektoren ins Abbild uebernehmen, Dateisystem pruefen, Dateien lesen
        with open(img, "r+b") as f:
            for l in open(f"{W}/{name}.txt.out"):
                v = list(map(int, l.split())); f.seek(v[0] * 512); f.write(bytes(v[1:]))
        got = subprocess.run(["mtype", "-i", drv, "::/SPINNENN.HIG"], capture_output=True, env=ENV).stdout
        want = bytearray(hig("SPINNENNETZ")) if exp == 2 else bytearray(32 + i % 64 for i in range(512))
        want[35] = 0x58  # aendert die Testbench beim (zweiten) Speichern
        after = run("mdir", "-i", drv, "-b", "::/").split()
        rest = sorted(after) == sorted(before + (["::/SPINNENN.HIG"] if exp == 6 else []))
        rest = rest and all(subprocess.run(["mtype", "-i", drv, p], capture_output=True, env=ENV).stdout == d for p, d in sums.items())
        ok = got == bytes(want) and rest; msg = "Datei am PC richtig" if ok else f"Datei am PC FALSCH {len(got)} {rest}"
        with open(img, "rb") as f, open(f"{W}/{name}.vol", "wb") as o: f.seek(off * 512); o.write(f.read())
        c = subprocess.run(["fsck.fat", "-n", f"{W}/{name}.vol"], capture_output=True, text=True, env=ENV)
        good = c.returncode == 0
        if x.get("lost"):  # nach Schreibfehlern darf ein unbenutzter Cluster uebrig bleiben, sonst nichts
            good = good or all(k not in c.stdout.lower() for k in ("differ", "bad", "cross", "wrong", "size"))
        ok = ok and good; msg += f", fsck {c.returncode}"
        if not good: msg += c.stdout
        os.remove(f"{W}/{name}.vol")
    os.remove(img)
    tail = [l.split("note): ")[-1] for l in log.splitlines() if "fertig" in l or "error" in l][:3]
    return ok, f"{'ok    ' if ok else 'FEHLER'} {name:17} {msg:32} {' | '.join(tail)}"
run("ghdl", "-a", "--std=08", f"--workdir={W}", *[f"{R}/{f}" for f in ("rtl/sd_file.vhd", "sim/sd_card_sim.vhd", "sim/tb_sd_file.vhd")])
run("ghdl", "-e", "--std=08", f"--workdir={W}", "tb_sd_file")
with ThreadPoolExecutor(8) as ex: res = list(ex.map(one, T))
print("\n".join(m for _, m in res)); sys.exit(0 if all(o for o, _ in res) else 1)
