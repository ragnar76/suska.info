/* Ladeprogramm: holt DOOM.BIN und eine WAD-Datei von der SD-Karte (FAT16
   oder FAT32, Hauptverzeichnis) ins SDRAM und startet Doom. */
#include <string.h>
#include "../sw/hw.h"
static uint8_t sec[512] __attribute__((aligned(4))), fat[512] __attribute__((aligned(4)));
static int sim, row = 4;

static void put(int x, int y, int c, const char *s) {
    for (; *s && x < 40; s++, x++) { int k = *s; if (k >= 'a' && k <= 'z') k -= 32; TEXT[y * 40 + x] = c << 6 | ((k - 32) & 63); if (sim) SIMOUT = k; }
    if (sim) SIMOUT = '\n';
}
static void num(char *d, uint32_t v, int w) { d[w] = 0; while (w--) { d[w] = '0' + v % 10; v /= 10; if (!v) { while (w--) d[w] = ' '; break; } } }
static void wait(uint32_t ms) { uint32_t t = MILLIS; while (MILLIS - t < ms) ; }

/* ---------------- SD-Karte ---------------- */
static uint32_t ctl; static int hc; static uint32_t fatcur;
static void ctrl(uint32_t v) { ctl = v; SPICTL = v; }
static uint8_t spi(uint8_t v) { SPI8 = v; while (SPICTL & 1) ; return SPI8; }
static int cmd(int c, uint32_t a) {
    int r, n = 0;
    if (c != 12) { ctrl(ctl | 1); spi(255); ctrl(ctl & ~1); while (spi(255) != 255) if (++n > 200000) return 255; }
    spi(0x40 | c); spi(a >> 24); spi(a >> 16); spi(a >> 8); spi(a); spi(c == 0 ? 0x95 : c == 8 ? 0x87 : 1);
    if (c == 12) spi(255);
    for (n = 0; n < 16; n++) if (!((r = spi(255)) & 0x80)) return r;
    return 255;
}
static const char *sd_init(void) {
    int i, r, v2; uint32_t t;
    if (SPICTL & 2) return "NO SD CARD";
    ctrl(2); wait(sim ? 1 : 250);                           /* Karte aus, alle Leitungen auf 0 */
    ctrl(100 << 8 | 1); wait(sim ? 1 : 250);                /* ein, 320 kHz */
    for (i = 0; i < 12; i++) spi(255);
    for (i = 0; (r = cmd(0, 0)) != 1; i++) if (i == 10) return "SD CARD DOES NOT ANSWER";
    v2 = cmd(8, 0x1AA) == 1; if (v2) { spi(255); spi(255); spi(255); if (spi(255) != 0xAA) return "SD CARD NOT USABLE"; }
    t = MILLIS;
    do { cmd(55, 0); r = cmd(41, v2 ? 0x40000000 : 0); if (MILLIS - t > 2000) return "SD CARD INIT FAILED"; } while (r);
    hc = 0; if (v2) { if (cmd(58, 0)) return "SD CARD INIT FAILED"; hc = spi(255) >> 6 & 1; spi(255); spi(255); spi(255); }
    if (cmd(16, 512)) return "SD CARD INIT FAILED";
    ctrl(1 << 8 | 1); fatcur = 0xFFFFFFFF;                  /* 16 MHz */
    return 0;
}
/* bis zu n Sektoren am Stueck nach d, Ergebnis = Zahl der fehlerfreien */
static uint32_t rd_run(uint32_t lba, uint32_t *d, uint32_t n) {
    uint32_t i, k, good = 0; int ok = 1, multi = n > 1;
    if (cmd(n > 1 ? 18 : 17, hc ? lba : lba << 9)) return 0;
    for (; n && ok; n--) {
        i = 0; while ((k = spi(255)) == 255) if (++i > 400000) break;
        if (k != 0xFE) { ok = 0; break; }
        SPICTL = ctl | 4; SPI32 = 0;
        for (i = 0; i < 127; i++) { while (SPICTL & 1) ; k = SPI32; SPI32 = 0; *d++ = k; }
        while (SPICTL & 1) ; *d++ = SPI32;
        spi(255); spi(255);
        if (SPICTL >> 16) ok = 0; else good++;
        if (n == 1) break;
    }
    if (multi) cmd(12, 0);
    ctrl(ctl | 1); spi(255); ctrl(ctl & ~1);
    return good;
}
static int rd(uint32_t lba, void *d, uint32_t n) {
    int t = 0;
    while (n) {                                             /* nach einem Fehler beim selben Sektor weiter */
        uint32_t k = rd_run(lba, d, n);
        lba += k; n -= k; d = (uint8_t *)d + (k << 9);
        if (!n) break;
        t = k ? 1 : t + 1;
        if (t == 5) return 0;
        if (t == 3) ctrl((ctl & 0xFF) | 4 << 8);            /* mehrmals derselbe: langsamer, 6,5 MHz */
    }
    return 1;
}
/* ---------------- FAT ---------------- */
static uint32_t fat0, data0, root, rootn, spc, clusters; static int f32;
static uint32_t g16(const uint8_t *p) { return p[0] | p[1] << 8; }
static uint32_t g32(const uint8_t *p) { return g16(p) | g16(p + 2) << 16; }
static int is_bpb(void) { return g16(sec + 510) == 0xAA55 && g16(sec + 11) == 512 && sec[13] && !(sec[13] & (sec[13] - 1)) && (sec[16] == 1 || sec[16] == 2) && g16(sec + 14); }
static const char *mount(void) {
    uint32_t p = 0, fs, tot; int i;
    if (!rd(0, sec, 1)) return "SD CARD READ ERROR";
    if (!is_bpb()) {
        uint32_t st[4]; for (i = 0; i < 4; i++) st[i] = sec[450 + 16 * i] ? g32(sec + 454 + 16 * i) : 0;
        if (g16(sec + 510) != 0xAA55) return "NO FAT FILE SYSTEM";
        for (i = 0; i < 4; i++) if (st[i]) { p = st[i]; if (!rd(p, sec, 1)) return "SD CARD READ ERROR"; if (is_bpb()) break; }
        if (i == 4) return "NO FAT FILE SYSTEM";
    }
    spc = sec[13]; fat0 = p + g16(sec + 14);
    fs = g16(sec + 22); if (!fs) fs = g32(sec + 36);
    tot = g16(sec + 19); if (!tot) tot = g32(sec + 32);
    rootn = (g16(sec + 17) * 32 + 511) / 512; root = fat0 + sec[16] * fs;
    data0 = root + rootn; clusters = (tot - (data0 - p)) / spc;
    if (clusters < 4085) return "FAT12 IS NOT SUPPORTED";
    f32 = clusters >= 65525; if (f32) root = g32(sec + 44);
    return 0;
}
static uint32_t next(uint32_t c) {
    uint32_t o = c * (f32 ? 4 : 2), s = fat0 + (o >> 9), v;
    if (s != fatcur) { fatcur = 0xFFFFFFFF; if (!rd(s, fat, 1)) return 0; fatcur = s; }
    v = f32 ? g32(fat + (o & 511)) & 0x0FFFFFFF : g16(fat + (o & 511));
    return v >= 2 && v < clusters + 2 ? v : 0;
}
/* Datei nach d, Name und Balken in Zeile y */
static int load(uint32_t c, uint32_t size, uint8_t *d, int y) {
    uint32_t left = (size + 511) >> 9, all = left, bar = 0;
    while (left) {
        uint32_t s = c, n = spc, e;
        if (!c) return 0;
        while (n < left && n < 128) { e = next(c); if (e != c + 1) { c = e; goto go; } c = e; n += spc; }
        c = n < left ? next(c) : 0;
go:     if (n > left) n = left;
        if (!rd(data0 + (s - 2) * spc, d, n)) return 0;
        d += n << 9; left -= n;
        while (bar < (all - left) * 38 / all) { TEXT[y * 40 + 1 + bar] = GREEN << 6 | ('>' - 32); bar++; }
    }
    return 1;
}
typedef struct { char name[13]; uint32_t clu, size; } file_t;
static file_t wads[9], prog; static int nwad;
static void scan_sec(int *end) {
    for (int i = 0; i < 512; i += 32) {
        uint8_t *e = sec + i; file_t f; int k, n = 0;
        if (!e[0]) { *end = 1; return; }
        if (e[0] == 0xE5 || (e[11] & 0x18)) continue;
        for (k = 0; k < 11; k++) { if (k == 8 && e[8] != ' ') f.name[n++] = '.'; if (e[k] != ' ') f.name[n++] = e[k]; }
        f.name[n] = 0; f.clu = g16(e + 26) | (f32 ? g16(e + 20) << 16 : 0); f.size = g32(e + 28);
        if (!memcmp(e, "DOOM    BIN", 11)) prog = f;
        else if (!memcmp(e + 8, "WAD", 3) && nwad < 9 && f.size > 1000000) wads[nwad++] = f;
    }
}
static const char *scan(void) {
    int end = 0; uint32_t i;
    nwad = 0; prog.size = 0;
    if (!f32) { for (i = 0; i < rootn && !end; i++) { if (!rd(root + i, sec, 1)) return "SD CARD READ ERROR"; scan_sec(&end); } }
    else for (uint32_t c = root; c && !end; c = next(c)) for (i = 0; i < spc && !end; i++) { if (!rd(data0 + (c - 2) * spc + i, sec, 1)) return "SD CARD READ ERROR"; scan_sec(&end); }
    for (int k = 0; k < nwad; k++) {                        /* nur vollstaendige Spieldateien */
        if (!rd(data0 + (wads[k].clu - 2) * spc, sec, 1)) return "SD CARD READ ERROR";
        if (memcmp(sec, "IWAD", 4) || wads[k].size > WAD_MAX) { nwad--; for (int j = k; j < nwad; j++) wads[j] = wads[j + 1]; k--; }
    }
    if (!prog.size) return "DOOM.BIN NOT FOUND";
    if (!nwad) return "NO GAME FILE (*.WAD) FOUND";
    return 0;
}
static int choose(void) {
    char b[24]; int k, w = 0; uint32_t t = MILLIS, v;
    if (nwad == 1) return 0;
    put(1, row, WHITE, "CHOOSE A GAME:");
    for (k = 0; k < nwad; k++) { b[0] = '1' + k; b[1] = ' '; b[2] = ' '; strcpy(b + 3, wads[k].name); put(3, row + 2 + k, WHITE, b); }
    while (KBD & 256) ;
    for (;;) {
        int left = 15 - (MILLIS - t) / 1000;
        if (left <= 0) break;
        num(b, left, 2); put(17, row, GREY, b);
        v = KBD;
        if (v & 256) {
            v &= 255;
            if (w) { w--; continue; }                       /* Rest eines Maus- oder Joystickpakets */
            if (v >= 0xF8 && v <= 0xFB) w = 2; else if (v == 0xFE || v == 0xFF) w = 1;
            else if (v >= 2 && v < 2 + (uint32_t)nwad) return v - 2;
        }
    }
    return 0;
}
static void start(uint32_t size) {
    void (*go)(uint32_t) = (void (*)(uint32_t))PROG_BASE;
    asm volatile(".option push\n.option arch, +zifencei\nfence.i\n.option pop");
    go(size);
}
void main(void) {
    const char *e; int k; char b[32];
    sim = INFO & 1; LED = 1; VIDEO = 0;
    for (k = 0; k < 1200; k++) TEXT[k] = 0;
    put(8, 1, WHITE, "SUSKA IV-B  DOOM LOADER");
    if (INFO & 2) start(REG(0x43EFFFFC));                   /* Simulation: alles schon im RAM */
    for (;;) {
        for (k = 120; k < 1200; k++) TEXT[k] = 0;
        row = 4;
        if (!(e = sd_init()) && !(e = mount()) && !(e = scan())) {
            file_t *w = &wads[choose()]; uint32_t t;
            for (k = 160; k < 1120; k++) TEXT[k] = 0;
            put(1, 4, GREY, "LOADING"); put(9, 4, WHITE, prog.name);
            if (!load(prog.clu, prog.size, (uint8_t *)PROG_BASE, 5)) e = "ERROR WHILE LOADING";
            else if (REG(PROG_BASE + 4) != PROG_MAGIC) e = "DOOM.BIN IS NOT VALID";
            else {
                put(1, 8, GREY, "LOADING"); put(9, 8, WHITE, w->name); num(b, w->size >> 20, 2); put(23, 8, GREY, b); put(26, 8, GREY, "MB");
                t = MILLIS;
                if (!load(w->clu, w->size, (uint8_t *)WAD_BASE, 9)) e = "ERROR WHILE LOADING";
                else {
                    num(b, MILLIS - t, 6); put(30, 8, GREY, b);
                    if (sim) { uint32_t s = 0, *p = (uint32_t *)WAD_BASE; for (uint32_t i = 0; i < w->size / 4; i++) s = s * 31 + p[i]; SIMOUT = '#'; for (k = 28; k >= 0; k -= 4) SIMOUT = "0123456789abcdef"[s >> k & 15]; SIMOUT = '\n'; SIMOUT = 0x80000000; }
                    start(w->size);
                }
            }
        }
        put(1, 14, RED, e); put(1, 16, GREY, "NEEDED IN THE ROOT DIRECTORY:"); put(3, 17, GREY, "DOOM.BIN"); put(3, 18, GREY, "DOOM.WAD, DOOM2.WAD OR SIMILAR");
        put(1, 20, GREY, "RETRY IN A MOMENT ..."); LED = 4;
        if (sim) SIMOUT = 0x80000001;
        wait(2500);
    }
}
