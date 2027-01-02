/* Kleine FAT16/FAT32-Ablage fuer Spielstaende im Hauptverzeichnis, GPL 2.
   Geschrieben wird nur in freie Cluster, in die Dateitabelle und in den
   eigenen Verzeichniseintrag. */
#include <string.h>
#include "fat.h"
static uint8_t sec[512] __attribute__((aligned(4))), tab[512] __attribute__((aligned(4)));
static uint32_t tab_s, fat0, fatn, fats, data0, root, rootn, spc, clusters, info; static int f32, tab_d;
static const char E_READ[] = "SD CARD READ ERROR", E_WRITE[] = "SD CARD WRITE ERROR", E_FAT[] = "SD CARD: BAD FILE SYSTEM";

static uint32_t g16(const uint8_t *p) { return p[0] | p[1] << 8; }
static uint32_t g32(const uint8_t *p) { return g16(p) | g16(p + 2) << 16; }
static void p16(uint8_t *p, uint32_t v) { p[0] = v; p[1] = v >> 8; }
static void p32(uint8_t *p, uint32_t v) { p16(p, v); p16(p + 2, v >> 16); }
static uint32_t lba(uint32_t c) { return data0 + (c - 2) * spc; }

static int is_bpb(void) { return g16(sec + 510) == 0xAA55 && g16(sec + 11) == 512 && sec[13] && !(sec[13] & (sec[13] - 1)) && (sec[16] == 1 || sec[16] == 2) && g16(sec + 14); }
const char *fat_mount(void) {
    uint32_t p = 0, tot; int i;
    tab_s = 0; tab_d = 0;
    if (!sd_read(0, sec, 1)) return E_READ;
    if (!is_bpb()) {
        uint32_t st[4]; for (i = 0; i < 4; i++) st[i] = sec[450 + 16 * i] ? g32(sec + 454 + 16 * i) : 0;
        if (g16(sec + 510) != 0xAA55) return E_FAT;
        for (i = 0; i < 4; i++) if (st[i]) { p = st[i]; if (!sd_read(p, sec, 1)) return E_READ; if (is_bpb()) break; }
        if (i == 4) return E_FAT;
    }
    spc = sec[13]; fat0 = p + g16(sec + 14); fatn = sec[16];
    fats = g16(sec + 22); if (!fats) fats = g32(sec + 36);
    tot = g16(sec + 19); if (!tot) tot = g32(sec + 32);
    rootn = (g16(sec + 17) * 32 + 511) / 512; root = fat0 + fatn * fats; data0 = root + rootn;
    if (tot <= data0 - p) return E_FAT;
    clusters = (tot - (data0 - p)) / spc;
    if (clusters < 4085) return "SD CARD: FAT12 NOT SUPPORTED";
    f32 = clusters >= 65525; info = 0;
    if ((clusters + 2) * (f32 ? 4 : 2) > fats * 512) return E_FAT;
    if (f32) { if (g16(sec + 40) & 0x80) return E_FAT; root = g32(sec + 44); i = g16(sec + 48); if (i && i != 0xFFFF) info = p + i; }
    return 0;
}

/* Dateitabelle mit einem Sektor Zwischenspeicher, geaenderte gehen in alle Kopien */
static int flush(void) {
    if (!tab_d) return 1;
    tab_d = 0;
    for (uint32_t i = 0; i < fatn; i++) if (!sd_write(tab_s + i * fats, tab, 1)) return 0;
    return 1;
}
static uint8_t *ent(uint32_t c) {
    uint32_t o = c * (f32 ? 4 : 2), s = fat0 + (o >> 9);
    if (s != tab_s) { if (!flush()) return 0; tab_s = 0; if (!sd_read(s, tab, 1)) return 0; tab_s = s; }
    return tab + (o & 511);
}
static int get(uint32_t c, uint32_t *v) { uint8_t *p = ent(c); if (!p) return 0; *v = f32 ? g32(p) & 0x0FFFFFFF : g16(p); return 1; }
static int set(uint32_t c, uint32_t v) {
    uint8_t *p = ent(c); if (!p) return 0;
    if (f32) p32(p, (g32(p) & 0xF0000000) | v); else p16(p, v);
    tab_d = 1; return 1;
}
#define VALID(c) ((c) >= 2 && (c) < clusters + 2)
#define CHAINEND 0x0FFFFFFF

static const char *freechain(uint32_t c, uint32_t *n) {
    uint32_t v; *n = 0;
    for (; VALID(c) && *n < clusters; c = v, ++*n) { if (!get(c, &v)) return E_READ; if (!set(c, 0)) return E_WRITE; }
    return flush() ? 0 : E_WRITE;
}
/* Kette aus n freien Clustern belegen; scheitert es, bleibt nichts belegt */
static const char *alloc(uint32_t n, uint32_t *first) {
    uint32_t c, v, last = 0, got = 0; *first = 0;
    for (c = 2; c < clusters + 2 && got < n; c++) {
        if (!get(c, &v)) return E_READ;
        if (v) continue;
        if (!set(c, CHAINEND)) return E_WRITE;
        if (last) { if (!set(last, c)) return E_WRITE; } else *first = c;
        last = c; got++;
    }
    if (got < n) { freechain(*first, &v); return "SD CARD FULL"; }
    return flush() ? 0 : E_WRITE;
}
static void count(int32_t d) {                              /* Zahl der freien Cluster nachfuehren */
    if (!info || !sd_read(info, sec, 1) || g32(sec) != 0x41615252 || g32(sec + 484) != 0x61417272) return;
    uint32_t v = g32(sec + 488);
    if (v != 0xFFFFFFFF) { p32(sec + 488, v + d <= clusters ? v + d : 0xFFFFFFFF); sd_write(info, sec, 1); }
}

/* Eintrag suchen: *at = Sektor (steht dann in sec), *off = Stelle darin. Nicht gefunden:
   erste freie Stelle (*at = 0: keine), *end = sie war das Ende des Verzeichnisses */
static const char *lookup(const char *name, uint32_t *at, int *off, int *end, int *found) {
    uint32_t c = root, i = 0, s, v, steps = 0; *at = 0; *found = 0; *end = 0; *off = 0;
    for (;;) {
        if (!f32) { if (i == rootn) return 0; s = root + i; }
        else {
            if (i == spc) { if (!get(c, &v)) return E_READ; if (!VALID(v) || ++steps > 4096) return 0; c = v; i = 0; }
            if (!VALID(c)) return E_FAT;
            s = lba(c) + i;
        }
        i++;
        if (!sd_read(s, sec, 1)) return E_READ;
        for (int o = 0; o < 512; o += 32) {
            uint8_t *e = sec + o;
            if (!e[0]) { if (!*at) { *at = s; *off = o; *end = 1; } return 0; }
            if (e[0] == 0xE5) { if (!*at) { *at = s; *off = o; } continue; }
            if ((e[11] & 0x18) || memcmp(e, name, 11)) continue;
            *at = s; *off = o; *found = 1; return 0;
        }
    }
}
const char *fat_load(const char *name, uint8_t *d, uint32_t max, uint32_t *len) {
    uint32_t at, c, left, n, size; int off, end, found; const char *e = lookup(name, &at, &off, &end, &found);
    *len = 0; if (e || !found) return e;
    c = g16(sec + off + 26) | (f32 ? g16(sec + off + 20) << 16 : 0); size = g32(sec + off + 28);
    if (!size || size > max) return 0;
    for (left = (size + 511) >> 9; left; left -= n, d += n << 9) {
        if (!VALID(c)) return E_FAT;
        n = left < spc ? left : spc;
        if (!sd_read(lba(c), d, n)) return E_READ;
        if (left > n && !get(c, &c)) return E_READ;
    }
    *len = size; return 0;
}
const char *fat_save(const char *name, const uint8_t *d, uint32_t len) {
    uint32_t at, first, c, n, v, old = 0, freed = 0, left = (len + 511) >> 9, need = (left + spc - 1) / spc, grown = 0; int off, end, found;
    const char *e = lookup(name, &at, &off, &end, &found);
    if (e) return e;
    if (found && (sec[off + 11] & 1)) return "SD CARD: FILE IS READ ONLY";
    if (!at) {                                              /* Verzeichnis voll: bei FAT32 verlaengern */
        if (!f32) return "SD CARD: DIRECTORY FULL";
        if ((e = alloc(1, &at))) return e;
        memset(sec, 0, 512); for (n = 0; n < spc; n++) if (!sd_write(lba(at) + n, sec, 1)) return E_WRITE;
        for (c = root; ; c = v) { if (!get(c, &v)) return E_READ; if (!VALID(v)) break; }
        if (!set(c, at) || !flush()) return E_WRITE;
        at = lba(at); off = 0; grown = 1;
    }
    if ((e = alloc(need, &first))) { count(-(int32_t)grown); return e; }
    for (c = first; left; left -= n, d += n << 9) {
        n = left < spc ? left : spc;
        if (!sd_write(lba(c), d, n)) { freechain(first, &v); return E_WRITE; }
        if (left > n && !get(c, &c)) return E_READ;
    }
    if (!sd_read(at, sec, 1)) { freechain(first, &v); return E_READ; }
    uint8_t *p = sec + off;
    if (found) old = g16(p + 26) | (f32 ? g16(p + 20) << 16 : 0);
    else { memset(p, 0, 32); memcpy(p, name, 11); p16(p + 16, 0x5C21); p16(p + 18, 0x5C21); if (end && off < 480) p[32] = 0; }
    p[11] |= 0x20; p16(p + 22, 0); p16(p + 24, 0x5C21);     /* 1.1.2026, es gibt keine Uhr */
    p16(p + 26, first); p16(p + 20, f32 ? first >> 16 : 0); p32(p + 28, len);
    /* Ende des Verzeichnisses rutscht in den naechsten Sektor: dort zuerst eintragen */
    if (end && off == 480 && (f32 ? (at + 1 - data0) % spc != 0 : at + 1 < root + rootn)) {
        uint8_t keep[512]; memcpy(keep, sec, 512);
        if (!sd_read(at + 1, sec, 1)) return E_READ;
        if (sec[0]) { sec[0] = 0; if (!sd_write(at + 1, sec, 1)) return E_WRITE; }
        memcpy(sec, keep, 512);
    }
    if (!sd_write(at, sec, 1)) return E_WRITE;
    if (old && (e = freechain(old, &freed))) return e;
    count((int32_t)freed - (int32_t)need - (int32_t)grown);
    return 0;
}
