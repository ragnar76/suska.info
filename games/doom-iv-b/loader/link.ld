MEMORY { ROM (rx) : ORIGIN = 0x00000000, LENGTH = 32K
         RAM (rwx) : ORIGIN = 0x43F00000, LENGTH = 1M }
ENTRY(_start)
SECTIONS {
  .boot : { KEEP(*(.boot)) . = ALIGN(4); } > ROM
  .prog : ALIGN(4) { _prog = .; *(.text .text.*) *(.rodata .rodata.* .srodata .srodata.*)
          *(.data .data.*) . = ALIGN(8); __global_pointer$ = . + 0x800; *(.sdata .sdata.*) . = ALIGN(4); _eprog = .; } > RAM AT > ROM
  _lprog = LOADADDR(.prog);
  .bss (NOLOAD) : { _bss = .; *(.sbss .sbss.* .bss .bss.* COMMON) . = ALIGN(4); _ebss = .; } > RAM
  _stack = ORIGIN(RAM) + LENGTH(RAM);
}
