#!/bin/bash
# Uebersetzt das System fuer Verilator nach $1/obj/Vsoc
set -e; cd "$(dirname "$0")/.."; W=${1:-/tmp/doom-sim}; mkdir -p $W
ghdl -a --std=08 --workdir=$W rtl/font_pkg.vhd rtl/sdram_ctrl.vhd rtl/ikbd.vhd rtl/uart_tx.vhd rtl/spi_sd.vhd rtl/video.vhd rtl/fm_pkg.vhd rtl/sound.vhd rtl/draw.vhd rtl/soc.vhd
ghdl --synth --std=08 --workdir=$W --out=verilog soc > $W/soc.v 2> $W/ghdl.log || { grep error $W/ghdl.log; exit 1; }
# Programmzaehler fuer Messungen ueber DPI melden (nur in dieser Kopie)
sed 's|^endmodule|  import "DPI-C" function void pc_probe(input int pc);\n  always @(posedge clk) if (cpu.lastStageIsValid) pc_probe(cpu.lastStagePc);\nendmodule|' rtl/cpu_wrap.v > $W/cpu_wrap_sim.v
verilator --cc --exe --build -j 8 -O3 -CFLAGS "-O3 -march=native" --x-assign fast --x-initial fast --noassert --top-module SOC --prefix Vsoc -Wno-fatal -Wno-lint -Wno-style --Mdir $W/obj $W/soc.v rtl/boot_rom.v $W/cpu_wrap_sim.v rtl/VexRiscv.v $PWD/sim/sim.cpp > $W/ver.log 2>&1 || { grep -i error $W/ver.log | cut -c1-250 | head; exit 1; }
cp rtl/boot.hex $W/
