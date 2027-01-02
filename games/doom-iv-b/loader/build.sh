#!/bin/bash
# Uebersetzt das Ladeprogramm nach ../rtl/boot.hex. Danach Quartus neu laufen lassen.
set -e; cd "$(dirname "$0")"; P=riscv64-unknown-elf; B=$(mktemp -d)
$P-gcc --specs=picolibc.specs -march=rv32im -mabi=ilp32 -mcmodel=medany -O2 -Wall -Wno-misleading-indentation -ffreestanding -fno-tree-loop-distribute-patterns -nostartfiles -Wl,--no-warn-rwx-segments -T link.ld -o $B/l.elf boot.S main.c ../sw/mem.c
$P-objcopy -O binary -j .boot -j .prog $B/l.elf $B/l.bin; $P-size $B/l.elf
python3 - $B/l.bin <<'PY'
import struct,sys
d=open(sys.argv[1],'rb').read(); d+=b'\0'*(-len(d)%4); assert len(d)<=16384, 'ROM voll'
w=struct.unpack('<%dI'%(len(d)//4),d)
open('../rtl/boot.hex','w').write(''.join('%08X\n'%x for x in w+(0,)*(4096-len(w))))
PY
rm -r $B
