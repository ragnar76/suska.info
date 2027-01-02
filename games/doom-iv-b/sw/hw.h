/* Register des Doom-Cores, siehe rtl/soc.vhd */
#pragma once
#include <stdint.h>
#define REG(a) (*(volatile uint32_t *)(a))
#define TEXT    ((volatile uint32_t *)0x80000000)
#define CYCLES  REG(0x80010000)
#define MILLIS  REG(0x80010004)
#define RESTART (REG(0x80010004) = 1)       /* ganzes System neu starten */
#define INFO    REG(0x80010008)
#define LED     REG(0x8001000C)
#define SIMOUT  REG(0x80010010)
#define VIDEO   REG(0x80010014)
#define KBD     REG(0x80010018)
#define UART    REG(0x8001001C)     /* schreiben: Zeichen senden, lesen: Bit 0 = alles gesendet */
#define SPI8    REG(0x80010020)
#define SPI32   REG(0x80010024)
#define SPICTL  REG(0x80010028)
#define DIVR    REG(0x80010034)     /* schreiben: 0xFFFFFFFF / x beginnen, lesen: Ergebnis */
#define DIVH    REG(0x80010038)
#define DIVL    REG(0x8001003C)
#define DIVD    REG(0x80010008)     /* schreiben: DIVH:DIVL / x beginnen */
#define PALETTE ((volatile uint32_t *)0x80012000)
#define DRAWQ   ((volatile uint32_t *)0x80018000)   /* Zeichenwerk, siehe rtl/draw.vhd */
#define DRAWMAP ((volatile uint32_t *)0x8001C000)
#define FRAMEBUF 0x80020000u                        /* 320 x 200, wartet auf das Zeichenwerk */
enum { WHITE, GREY, GREEN, RED };
/* Aufteilung des SDRAMs */
#define PROG_BASE 0x40000000u
#define WAD_BASE  0x42000000u
#define WAD_MAX   0x01E00000u           /* 30 MB */
/* Zusatz-WAD: bis 14 MB vor der Spieldatei, groessere dahinter. Das Ladeprogramm legt hier ab: */
#define ADD_BASE  0x41200000u
#define ADD_MAX   0x00E00000u
#define ADD_INFO  ((volatile uint32_t *)0x43EFFFE0)   /* Kennung, Adresse, Groesse */
#define ADD_MAGIC 0x31444441u          /* "ADD1" */
#define PROG_MAGIC 0x31535553u          /* "SUS1" */
