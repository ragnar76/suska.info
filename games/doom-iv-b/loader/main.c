/* Ladeprogramm: holt DOOM.BIN und eine WAD-Datei von der SD-Karte (FAT16
   oder FAT32, Hauptverzeichnis) ins SDRAM und startet Doom. */
#include <string.h>
#include "../sw/hw.h"
static uint8_t sec[512] __attribute__((aligned(4))), fat[512] __attribute__((aligned(4)));
static int sim;

static void put(int x, int y, int c, const char *s) {
    for (; *s && x < 40; s++, x++) { int k = *s; if (k == '~') k = 92; if (k >= 'a' && k <= 'z') k -= 32; TEXT[y * 40 + x] = c << 6 | ((k - 32) & 63); if (sim) SIMOUT = k; }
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
    ctrl(120 << 8 | 1); wait(sim ? 1 : 250);                /* ein, 355 kHz */
    for (i = 0; i < 12; i++) spi(255);
    for (i = 0; (r = cmd(0, 0)) != 1; i++) if (i == 10) return "SD CARD DOES NOT ANSWER";
    v2 = cmd(8, 0x1AA) == 1; if (v2) { spi(255); spi(255); spi(255); if (spi(255) != 0xAA) return "SD CARD NOT USABLE"; }
    t = MILLIS;
    do { cmd(55, 0); r = cmd(41, v2 ? 0x40000000 : 0); if (MILLIS - t > 2000) return "SD CARD INIT FAILED"; } while (r);
    hc = 0; if (v2) { if (cmd(58, 0)) return "SD CARD INIT FAILED"; hc = spi(255) >> 6 & 1; spi(255); spi(255); spi(255); }
    if (cmd(16, 512)) return "SD CARD INIT FAILED";
    ctrl(1 << 8 | 1); fatcur = 0xFFFFFFFF;                  /* 21,5 MHz */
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
        if (t == 3) ctrl((ctl & 0xFF) | 4 << 8);            /* mehrmals derselbe: langsamer, 8,6 MHz */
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
#define NFIND 64
/* kind: Bit 0 Doom (E1M1), Bit 1 Doom II (MAP01); title: Name des Spiels oder ersetzte Level */
typedef struct { file_t f; int kind; char title[24]; } wad_t;
static file_t found[NFIND], prog; static wad_t games[NFIND], adds[NFIND]; static int nfound, ngame, nadd, nbig; static char big[13];
static void scan_sec(int *end) {
    for (int i = 0; i < 512; i += 32) {
        uint8_t *e = sec + i; file_t f; int k, n = 0;
        if (!e[0]) { *end = 1; return; }
        if (e[0] == 0xE5 || (e[11] & 0x18)) continue;
        for (k = 0; k < 11; k++) { if (k == 8 && e[8] != ' ') f.name[n++] = '.'; if (e[k] != ' ') f.name[n++] = e[k]; }
        f.name[n] = 0; f.clu = g16(e + 26) | (f32 ? g16(e + 20) << 16 : 0); f.size = g32(e + 28);
        if (!memcmp(e, "DOOM    BIN", 11)) prog = f;
        else if (!memcmp(e + 8, "WAD", 3) && nfound < NFIND && f.size > 12 && f.clu >= 2) found[nfound++] = f;
    }
}
/* Inhaltsverzeichnis der WAD durchgehen: Welches Spiel ist es, welche Level stecken darin? */
static int look(wad_t *w, int iwad, uint32_t n, uint32_t o) {
    enum { E2 = 1, E4 = 2, TNT = 4, PLUT = 8, FREE = 16, NEU = 32, E1M1 = 64, MAP01 = 128 };
    static const struct { char n[9]; uint8_t f; } mark[] = { { "E2M1", E2 }, { "E4M1", E4 }, { "REDTNT2", TNT }, { "CAMO1", PLUT }, { "FREEDOOM", FREE }, { "GAMECONF", NEU }, { "E1M1", E1M1 }, { "MAP01", MAP01 } };
    char lo[2][6] = { "", "" }, hi[2][6] = { "", "" }, nm[9]; int flags = 0, doom2, t; uint32_t c = w->f.clu, at = 0, s, have = ~0u;
    if (o >= w->f.size || n > (w->f.size - o) / 16) { strcpy(w->title, "DAMAGED FILE"); w->kind = 0; return 1; }
    for (; n--; o += 16) {
        for (int b = 0; b < 8; b++) {                       /* Eintraege muessen nicht an Sektorgrenzen liegen */
            uint32_t p = o + 8 + b; s = p >> 9;
            if (s != have) {
                while (at < s / spc) { c = next(c); at++; if (!c) return 0; }
                if (!rd(data0 + (c - 2) * spc + s % spc, sec, 1)) return 0;
                have = s;
            }
            nm[b] = sec[p & 511]; if (nm[b] >= 'a' && nm[b] <= 'z') nm[b] -= 32;
        }
        nm[8] = 0;
#define DIG(x) ((x) >= '0' && (x) <= '9')
        t = nm[0] == 'E' && DIG(nm[1]) && nm[2] == 'M' && DIG(nm[3]) && !nm[4] ? 0 : !memcmp(nm, "MAP", 3) && DIG(nm[3]) && DIG(nm[4]) && !nm[5] ? 1 : -1;
        if (t >= 0) { if (!lo[t][0] || strcmp(nm, lo[t]) < 0) strcpy(lo[t], nm); if (strcmp(nm, hi[t]) > 0) strcpy(hi[t], nm); }
        for (unsigned k = 0; k < sizeof mark / sizeof *mark; k++) if (!strncmp(nm, mark[k].n, 8)) flags |= mark[k].f;
    }
    w->kind = (lo[0][0] ? 1 : 0) | (lo[1][0] ? 2 : 0); doom2 = lo[1][0] && !lo[0][0];
    if (iwad) {
        int both = (flags & (TNT | PLUT)) == (TNT | PLUT);
        w->kind = doom2 ? 2 : 1;
        strcpy(w->title, flags & FREE ? (doom2 ? "FREEDOOM PHASE 2" : "FREEDOOM PHASE 1") : doom2 ? (both || !(flags & (TNT | PLUT)) ? "DOOM II" : flags & TNT ? "FINAL DOOM: TNT" : "FINAL DOOM: PLUTONIA")
            : flags & E4 ? "THE ULTIMATE DOOM" : flags & E2 ? "DOOM" : flags & E1M1 ? "DOOM SHAREWARE" : "");
        if (flags & NEU && strlen(w->title) < 18) strcat(w->title, " NEW");
    } else if (!w->kind) strcpy(w->title, "NO LEVELS");
    else { t = lo[0][0] ? 0 : 1; strcpy(w->title, lo[t]); if (strcmp(lo[t], hi[t])) { strcat(w->title, " - "); strcat(w->title, hi[t]); } }
    return 1;
}
static const char *scan(void) {
    int end = 0; uint32_t i;
    nfound = ngame = nadd = nbig = 0; prog.size = 0;
    if (!f32) { for (i = 0; i < rootn && !end; i++) { if (!rd(root + i, sec, 1)) return "SD CARD READ ERROR"; scan_sec(&end); } }
    else for (uint32_t c = root; c && !end; c = next(c)) for (i = 0; i < spc && !end; i++) { if (!rd(data0 + (c - 2) * spc + i, sec, 1)) return "SD CARD READ ERROR"; scan_sec(&end); }
    for (int k = 0; k < nfound; k++) {                      /* IWAD = ganzes Spiel, PWAD = Zusatz */
        wad_t w; int iwad; memset(&w, 0, sizeof w); w.f = found[k];
        if (!rd(data0 + (w.f.clu - 2) * spc, sec, 1)) return "SD CARD READ ERROR";
        iwad = !memcmp(sec, "IWAD", 4);
        if (!iwad && memcmp(sec, "PWAD", 4)) continue;
        if (w.f.size > WAD_MAX) { if (!nbig++) strcpy(big, w.f.name); continue; }
        if (!look(&w, iwad, g32(sec + 4), g32(sec + 8))) return "SD CARD READ ERROR";
        if (iwad) games[ngame++] = w; else adds[nadd++] = w;
    }
    if (!prog.size) return "DOOM.BIN NOT FOUND";
    if (!ngame) return "NO GAME FILE (*.WAD) FOUND";
    return 0;
}
/* Auswahl mit Cursortasten, Joystick oder Ziffern; ohne Eingabe gilt nach 15 Sekunden der erste Eintrag.
   kind: nur Eintraege, die zum Spiel passen (0 = alle). none: erster Eintrag ist "NONE". Ergebnis -1 = keiner */
#define ROWS 20
static int pick(const char *title, const wad_t *l, int n, int kind, int none) {
    static int8_t idx[NFIND + 1]; char b[24]; int k, w = 0, joy = 0, old = 0, sel = 0, touched = 0, all = 0, top = -1, shown = -1, typed = -1; uint32_t t, v, tt = 0;
    if (none) idx[all++] = -1;
    for (k = 0; k < n; k++) if (!kind || !l[k].kind || (l[k].kind & kind)) idx[all++] = k;
    if (all == 1) return idx[0];
    for (k = 120; k < 1200; k++) TEXT[k] = 0;
    put(1, 3, WHITE, title); put(1, 29, GREY, "CURSOR KEYS + RETURN, OR JOYSTICK");
    if (none) put(1, 27, GREY, kind == 2 ? "OTHER LEVELS: TYPE IDCLEV07 FOR MAP07" : "OTHER LEVELS: TYPE IDCLEV51 FOR E5M1");
    while (KBD & 256) ;
    for (t = MILLIS;;) {
        int left = 15 - (MILLIS - t) / (sim ? 10 : 1000), up = 0, dn = 0, go = 0, nt = top < 0 ? 0 : top;
        if (sel < nt) nt = sel;
        if (sel >= nt + ROWS) nt = sel - ROWS + 1;
        if (nt != top) {                                    /* sichtbaren Ausschnitt zeichnen */
            top = nt;
            for (k = 0; k < ROWS * 40; k++) TEXT[5 * 40 + k] = 0;
            for (k = 0; k < ROWS && top + k < all; k++) {
                int d = top + k + !none, e = idx[top + k];
                num(b, d, 2); put(3, 5 + k, GREY, b);
                if (e < 0) put(6, 5 + k, WHITE, "NONE");
                else if (none) { put(6, 5 + k, WHITE, l[e].f.name); put(20, 5 + k, GREY, l[e].title); }
                else { put(6, 5 + k, WHITE, l[e].title[0] ? l[e].title : l[e].f.name); put(28, 5 + k, GREY, l[e].f.name); }
            }
        }
        for (k = 0; k < ROWS; k++) TEXT[(5 + k) * 40 + 2] = k == sel - top ? GREEN << 6 | ('>' - 32) : 0;
        if (!none && sel != shown) {                        /* wie viele Zusatz-WADs passen zum gewaehlten Spiel? */
            int c = 0, x = shown = sel; x = idx[x];
            for (k = 0; k < nadd; k++) if (!adds[k].kind || (adds[k].kind & l[x].kind)) c++;
            for (k = 0; k < 40; k++) TEXT[26 * 40 + k] = 0;
            if (c) { num(b, c, 2); put(1, 26, GREEN, b); put(4, 26, GREEN, c > 1 ? "ADD-ONS FIT THIS GAME: PRESS RETURN" : "ADD-ON FITS THIS GAME: PRESS RETURN"); }
            else put(1, 26, GREY, "NO ADD-ONS FOR THIS GAME");
            if (nbig) { put(1, 27, GREY, "TOO LARGE (MAX 30 MB):"); put(24, 27, GREY, big); if (nbig > 1) put(37, 27, GREY, "..."); }
        }
        if (!touched) { if (left <= 0) return idx[sel]; num(b, left, 2); } else strcpy(b, "  ");
        if (!sim) put(36, 3, GREY, b);
        if (typed >= 0 && MILLIS - tt > (sim ? 30 : 1200)) return idx[sel];   /* keine zweite Ziffer mehr */
        v = KBD; if (!(v & 256)) continue;
        v &= 255;
        if (w) {                                            /* Rest eines Maus- oder Joystickpakets */
            w--; if (!joy) continue;
            joy = 0; up = v & ~old & 1; dn = (v & ~old) >> 1 & 1; go = (v & ~old) >> 7 & 1; old = v;
        } else if (v >= 0xF8 && v <= 0xFB) { w = 2; joy = 0; continue; }
        else if (v == 0xFE || v == 0xFF) { w = 1; joy = 1; continue; }
        else if (v == 0x48) up = 1; else if (v == 0x50) dn = 1; else if (v == 0x1C || v == 0x39 || v == 0x72) go = 1;
        else if (v >= 2 && v <= 11) {   /* ein- oder zweistellige Nummer */
            int m = all - 1 + !none, d = (typed > 0 ? typed * 10 : 0) + (v == 11 ? 0 : v - 1);
            if (d <= m && d >= !none) { sel = d - !none; touched = 1; typed = d; tt = MILLIS; if (!d || d * 10 > m) go = 1; }
        }
        if (up || dn || go) { touched = 1; typed = -1; }
        if (up) sel = sel ? sel - 1 : all - 1;
        if (dn) sel = sel < all - 1 ? sel + 1 : 0;
        if (go) return idx[sel];
    }
}
static void sum(uint32_t a, uint32_t n) { uint32_t s = 0, *p = (uint32_t *)a; for (uint32_t i = 0; i < n / 4; i++) s = s * 31 + p[i]; SIMOUT = '#'; for (int k = 28; k >= 0; k -= 4) SIMOUT = "0123456789abcdef"[s >> k & 15]; SIMOUT = '\n'; }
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
        if (!(e = sd_init()) && !(e = mount()) && !(e = scan())) {
            wad_t *g = &games[pick("CHOOSE A GAME:", games, ngame, 0, 0)]; file_t *w = &g->f, *x = 0; uint32_t t, xa = ADD_BASE;
            if ((k = pick("CHOOSE AN ADD-ON:", adds, nadd, g->kind, 1)) >= 0) x = &adds[k].f;
            for (k = 120; k < 1200; k++) TEXT[k] = 0;
            if (x && x->size > ADD_MAX) xa = (WAD_BASE + w->size + 1023) & ~511u;
            put(1, 4, GREY, "LOADING"); put(9, 4, WHITE, prog.name);
            if (x && xa != ADD_BASE && xa + x->size > WAD_BASE + WAD_MAX) e = "ADD-ON IS TOO LARGE FOR THIS GAME";
            else if (!load(prog.clu, prog.size, (uint8_t *)PROG_BASE, 5)) e = "ERROR WHILE LOADING";
            else if (REG(PROG_BASE + 4) != PROG_MAGIC) e = "DOOM.BIN IS NOT VALID";
            else {
                put(1, 7, GREY, "LOADING"); put(9, 7, WHITE, w->name); num(b, w->size >> 20, 2); put(23, 7, GREY, b); put(26, 7, GREY, "MB");
                t = MILLIS;
                if (!load(w->clu, w->size, (uint8_t *)WAD_BASE, 8)) e = "ERROR WHILE LOADING";
                else {
                    num(b, MILLIS - t, 6); put(30, 7, GREY, b);
                    if (x) { put(1, 10, GREY, "LOADING"); put(9, 10, WHITE, x->name); if (!load(x->clu, x->size, (uint8_t *)xa, 11)) e = "ERROR WHILE LOADING"; }
                    if (!e) {
                        ADD_INFO[0] = x ? ADD_MAGIC : 0; ADD_INFO[1] = xa; ADD_INFO[2] = x ? x->size : 0;
                        if (sim) { sum(WAD_BASE, w->size); if (x) sum(xa, x->size); SIMOUT = 0x80000000; }
                        start(w->size);
                    }
                }
            }
        }
        put(1, 14, RED, e); put(1, 16, GREY, "NEEDED IN THE ROOT DIRECTORY:"); put(3, 17, GREY, "DOOM.BIN"); put(3, 18, GREY, "DOOM.WAD, DOOM2.WAD OR SIMILAR");
        put(1, 20, GREY, "RETRY IN A MOMENT ..."); LED = 4;
        if (sim) SIMOUT = 0x80000001;
        wait(2500);
    }
}
