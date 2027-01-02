MEMORY { RAM (rwx) : ORIGIN = 0x40000000, LENGTH = 18M }
ENTRY(_start)
SECTIONS {
  .prog : { KEEP(*(.head)) *(.text.hot*) *(.text.R_* .text.__wrap_R_* .text.span .text.composite .text.FixedDiv .text.SlopeDiv .text.P_Cross* .text.P_Divline* .text.P_CheckSight) *(.text .text.*) *(.rodata .rodata.* .srodata .srodata.*)
          *(.data .data.*) . = ALIGN(8); __global_pointer$ = . + 0x800; *(.sdata .sdata.*) . = ALIGN(4); } > RAM
  .tdata : { *(.tdata .tdata.*) } > RAM
  .tbss (NOLOAD) : { *(.tbss .tbss.*) } > RAM
  ASSERT(SIZEOF(.tdata) == 0 && SIZEOF(.tbss) <= 64, "TLS anpassen")
  .bss (NOLOAD) : { _bss = .; _tls = .; . += 64; *(.sbss .sbss.* .bss .bss.* COMMON) . = ALIGN(16); _ebss = .; } > RAM
  __heap_start = .;
  __heap_end = ORIGIN(RAM) + LENGTH(RAM);
  _stack = 0x43EFF000;
}
