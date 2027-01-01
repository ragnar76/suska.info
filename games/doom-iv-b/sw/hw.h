/* Register des Doom-Cores, siehe rtl/soc.vhd */
#pragma once
#include <stdint.h>
#define REG(a) (*(volatile uint32_t *)(a))
#define TEXT    ((volatile uint32_t *)0x80000000)
#define CYCLES  REG(0x80010000)
#define MILLIS  REG(0x80010004)
#define INFO    REG(0x80010008)
#define LED     REG(0x8001000C)
#define SIMOUT  REG(0x80010010)
#define VIDEO   REG(0x80010014)
#define KBD     REG(0x80010018)
#define SPI8    REG(0x80010020)
#define SPI32   REG(0x80010024)
#define SPICTL  REG(0x80010028)
#define PALETTE ((volatile uint32_t *)0x80012000)
#define FRAME(p) ((volatile uint32_t *)(0x80020000 + (p) * 0x10000))
enum { WHITE, GREY, GREEN, RED };
/* Aufteilung des SDRAMs */
#define PROG_BASE 0x40000000u
#define WAD_BASE  0x42000000u
#define WAD_MAX   0x01E00000u           /* 30 MB */
#define PROG_MAGIC 0x31535553u          /* "SUS1" */
