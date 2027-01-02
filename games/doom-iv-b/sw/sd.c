/* SD-Karte im laufenden Spiel: lesen und schreiben, GPL 2.
   Das Ladeprogramm (loader/main.c) hat seinen eigenen, nur lesenden Teil. */
#include <string.h>
#include "hw.h"
#include "fat.h"
static uint32_t ctl; static int hc;
static void ctrl(uint32_t v) { ctl = v; SPICTL = v; }
static uint8_t spi(uint8_t v) { SPI8 = v; while (SPICTL & 1) ; return SPI8; }
static void wait(uint32_t ms) { uint32_t t = MILLIS; while (MILLIS - t < ms) ; }
static int idle(uint32_t ms) { uint32_t t = MILLIS; while (spi(255) != 255) if (MILLIS - t > ms) return 0; return 1; }
static int cmd(int c, uint32_t a) {
    int r, n;
    if (c != 12) { ctrl(ctl | 1); spi(255); ctrl(ctl & ~1); if (!idle(500)) return 255; }
    spi(0x40 | c); spi(a >> 24); spi(a >> 16); spi(a >> 8); spi(a); spi(c == 0 ? 0x95 : c == 8 ? 0x87 : 1);
    if (c == 12) spi(255);
    for (n = 0; n < 16; n++) if (!((r = spi(255)) & 0x80)) return r;
    return 255;
}
static void release(void) { ctrl(ctl | 1); spi(255); }
const char *sd_init(void) {
    int i, r, v2, sim = INFO & 1; uint32_t t;
    if (SPICTL & 2) return "NO SD CARD";
    ctrl(2); wait(sim ? 1 : 100);                           /* Karte aus, alle Leitungen auf 0 */
    ctrl(120 << 8 | 1); wait(sim ? 1 : 100);                /* ein, 355 kHz */
    for (i = 0; i < 12; i++) spi(255);
    for (i = 0; (r = cmd(0, 0)) != 1; i++) if (i == 10) return "SD CARD DOES NOT ANSWER";
    v2 = cmd(8, 0x1AA) == 1; if (v2) { spi(255); spi(255); spi(255); if (spi(255) != 0xAA) return "SD CARD NOT USABLE"; }
    t = MILLIS;
    do { cmd(55, 0); r = cmd(41, v2 ? 0x40000000 : 0); if (MILLIS - t > 2000) return "SD CARD INIT FAILED"; } while (r);
    hc = 0; if (v2) { if (cmd(58, 0)) return "SD CARD INIT FAILED"; hc = spi(255) >> 6 & 1; spi(255); spi(255); spi(255); }
    if (cmd(16, 512)) return "SD CARD INIT FAILED";
    ctrl(1 << 8 | 1);                                       /* 21,5 MHz */
    return 0;
}
int sd_protected(void) { return SPICTL >> 2 & 1; }
static int rd1(uint32_t lba, uint32_t *d) {
    uint32_t i, k, t;
    if (cmd(17, hc ? lba : lba << 9)) return 0;
    t = MILLIS; while ((k = spi(255)) == 255) if (MILLIS - t > 300) return 0;
    if (k != 0xFE) return 0;
    SPICTL = ctl | 4; SPI32 = 0;
    for (i = 0; i < 127; i++) { while (SPICTL & 1) ; k = SPI32; SPI32 = 0; *d++ = k; }
    while (SPICTL & 1) ; *d = SPI32;
    spi(255); spi(255);
    return !(SPICTL >> 16);
}
/* vergleichen, ohne Zwischenspeicher fuer den Aufrufer */
static uint32_t chk[128];
static int wr1(uint32_t lba, const uint8_t *d) {
    int i, r;
    if (cmd(24, hc ? lba : lba << 9)) return 0;
    spi(255); spi(0xFE);
    for (i = 0; i < 512; i++) { SPI8 = *d++; while (SPICTL & 1) ; }
    spi(255); spi(255);                                     /* die Karte prueft im SPI-Modus keine CRC */
    for (i = 0; i < 8 && ((r = spi(255)) & 0x11) != 1; i++) ;
    return (r & 0x1F) == 5 && idle(1000);
}
static void slower(int k) { if (k == 2) ctrl((ctl & 0xFF) | 5 << 8); }   /* nach zwei Fehlern 7 MHz */
int sd_read(uint32_t lba, void *d, uint32_t n) {
    for (; n; n--, lba++, d = (uint8_t *)d + 512) { int k = 0; while (!rd1(lba, d)) { if (++k == 5) { release(); return 0; } slower(k); } }
    release(); return 1;
}
int sd_write(uint32_t lba, const void *d, uint32_t n) {
    for (; n; n--, lba++, d = (const uint8_t *)d + 512) {   /* jeder Sektor wird zur Kontrolle gelesen */
        int k = 0; while (!(wr1(lba, d) && rd1(lba, chk) && !memcmp(chk, d, 512))) { if (++k == 4) { release(); return 0; } slower(k); }
    }
    release(); return 1;
}
