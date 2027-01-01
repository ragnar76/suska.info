/* Anpassung von Doom (doomgeneric) an den Doom-Core der Suska-IV-B:
   Bild, Palette, Tastatur, Maus, Joystick, Zeit, Dateien im RAM, Konsole.
   Steht wie der Doom-Quellcode unter der GPL 2. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <errno.h>
#include <fcntl.h>
#include <sys/stat.h>
#include "hw.h"
#include "doomtype.h"
#include "doomkeys.h"
#include "d_event.h"
#include "d_main.h"
#include "i_system.h"
#include "i_video.h"
#include "m_argv.h"
#include "tables.h"
#include "v_video.h"
#include "w_file.h"
#include "z_zone.h"
#include "doomgeneric.h"

static int sim;
static uint32_t wad_size;

/* ---------------- Konsole: Text 40 x 30 ---------------- */
static uint8_t con[1200]; static int cx, cy;
static int con_put(char c, FILE *f) {
    (void)f;
    if (sim) SIMOUT = (uint8_t)c;
    if (c == '\r') { cx = 0; return 0; }
    if (c != '\n') {
        int k = c == '\t' ? ' ' : c; if (k >= 'a' && k <= 'z') k -= 32; if (k < 32 || k > 95) k = '?';
        con[cy * 40 + cx] = k - 32; TEXT[cy * 40 + cx] = k - 32;
        if (++cx < 40) return 0;
    }
    cx = 0;
    if (++cy == 30) {
        cy = 29; memmove(con, con + 40, 1160); memset(con + 1160, 0, 40);
        for (int i = 0; i < 1200; i++) TEXT[i] = con[i];
    }
    return 0;
}
static FILE con_file = FDEV_SETUP_STREAM(con_put, NULL, NULL, _FDEV_SETUP_WRITE);
FILE *const stdout = &con_file; FILE *const stderr = &con_file; FILE *const stdin = &con_file;

extern void sound_quiet(void);
void _exit(int code) { sound_quiet();                                   /* Fehler: Meldung stehen lassen */
    VIDEO = 0; LED = 4; puts("\nSTOPPED. PRESS RESET TO RESTART.");
    if (sim) SIMOUT = 0x80000000u | (code != 0);
    for (;;) ;
}
static void reboot(void) { sound_quiet();                               /* Quit im Menue: zurueck ins Ladeprogramm */
    VIDEO = 0; if (sim) SIMOUT = 0x80000000u;
    ((void (*)(void))0)();
}

/* ---------------- Schiefe Zugriffe nachbilden ---------------- */
extern void sound_irq(void), sound_quiet(void);
uint32_t trap_c(uint32_t *x, uint32_t cause, uint32_t pc, uint32_t addr) {
    if (cause >> 31) { sound_irq(); return pc; }
    uint32_t i = *(uint32_t *)(pc & ~3u), f = i >> 12 & 7; uint8_t *p = (uint8_t *)addr;
    if (cause == 4 && (i & 0x7F) == 0x03) {
        uint32_t v = p[0] | p[1] << 8;
        if (f == 2) v |= p[2] << 16 | (uint32_t)p[3] << 24; else if (f == 1) v = (int16_t)v;
        if (i >> 7 & 31) x[i >> 7 & 31] = v;
        return pc + 4;
    }
    if (cause == 6 && (i & 0x7F) == 0x23) {
        uint32_t r = i >> 20 & 31, v = r ? x[r] : 0;
        p[0] = v; p[1] = v >> 8; if (f == 2) { p[2] = v >> 16; p[3] = v >> 24; }
        return pc + 4;
    }
    printf("\nTRAP %u PC %08x ADR %08x RA %08x\n", (unsigned)cause, (unsigned)pc, (unsigned)addr, (unsigned)x[1]);
    _exit(1);
}

/* ---------------- Dateien im RAM (Spielstaende bis zum Ausschalten) ---------------- */
#define NFILES 24
static struct { char name[64]; uint8_t *d; uint32_t len, cap; } fs[NFILES];
static struct { int used, f, wr; uint32_t pos; } fds[8];
static const char *base(const char *p) { const char *s = strrchr(p, '/'); return s ? s + 1 : p; }
static int find(const char *p) { for (int i = 0; i < NFILES; i++) if (fs[i].name[0] && !strcasecmp(fs[i].name, base(p))) return i; return -1; }
int open(const char *p, int fl, ...) {
    int f = find(p), h;
    if (f < 0) {
        if (!(fl & O_CREAT)) { errno = ENOENT; return -1; }
        for (f = 1; f < NFILES && fs[f].name[0]; f++) ;
        if (f == NFILES || strlen(base(p)) > 63) { errno = ENOSPC; return -1; }
        strcpy(fs[f].name, base(p)); fs[f].len = 0;
    }
    if (f == 0 && (fl & O_ACCMODE) != O_RDONLY) { errno = EACCES; return -1; }
    for (h = 0; h < 8 && fds[h].used; h++) ;
    if (h == 8) { errno = EMFILE; return -1; }
    if (fl & O_TRUNC) fs[f].len = 0;
    fds[h].used = 1; fds[h].f = f; fds[h].pos = fl & O_APPEND ? fs[f].len : 0;
    return h + 3;
}
int close(int h) { if (h >= 3) fds[h - 3].used = 0; return 0; }
ssize_t read(int h, void *b, size_t n) {
    h -= 3; if (h < 0) return 0;
    uint32_t l = fs[fds[h].f].len, p = fds[h].pos; if (p >= l) return 0; if (n > l - p) n = l - p;
    memcpy(b, fs[fds[h].f].d + p, n); fds[h].pos += n; return n;
}
ssize_t write(int h, const void *b, size_t n) {
    h -= 3; if (h < 0) return n;
    int f = fds[h].f; uint32_t e = fds[h].pos + n;
    if (e > fs[f].cap) { uint32_t c = e + 65536; uint8_t *d = realloc(fs[f].d, c); if (!d) { errno = ENOSPC; return -1; } fs[f].d = d; fs[f].cap = c; }
    memcpy(fs[f].d + fds[h].pos, b, n); fds[h].pos = e; if (e > fs[f].len) fs[f].len = e;
    return n;
}
off_t lseek(int h, off_t o, int w) {
    h -= 3; if (h < 0) return -1;
    fds[h].pos = (w == SEEK_SET ? 0 : w == SEEK_CUR ? fds[h].pos : fs[fds[h].f].len) + o; return fds[h].pos;
}
int unlink(const char *p) { int f = find(p); if (f <= 0) { errno = ENOENT; return -1; } fs[f].name[0] = 0; fs[f].len = 0; return 0; }
int remove(const char *p) { return unlink(p); }
int rename(const char *a, const char *b) { int f = find(a); if (f <= 0) { errno = ENOENT; return -1; } unlink(b); strcpy(fs[f].name, base(b)); return 0; }
int mkdir(const char *p, mode_t m) { (void)p; (void)m; return 0; }
int system(const char *c) { (void)c; return -1; }

/* Die WAD-Datei liegt schon im Speicher, Doom greift direkt darauf zu */
static wad_file_t wadf;
static wad_file_t *wad_open(char *p);
static void wad_close(wad_file_t *w) { (void)w; }
static size_t wad_read(wad_file_t *w, unsigned int o, void *b, size_t n) {
    if (o >= w->length) return 0; if (n > w->length - o) n = w->length - o;
    memcpy(b, w->mapped + o, n); return n;
}
wad_file_class_t stdc_wad_file = { wad_open, wad_close, wad_read };
static wad_file_t *wad_open(char *p) {
    if (find(p) != 0) return NULL;
    wadf.file_class = &stdc_wad_file; wadf.mapped = (byte *)WAD_BASE; wadf.length = wad_size; return &wadf;
}

/* ---------------- Zeit ---------------- */
uint32_t DG_GetTicksMs(void) { return MILLIS; }
void DG_SleepMs(uint32_t ms) { uint32_t t = MILLIS; while (MILLIS - t < ms) ; }

/* ---------------- Tastatur, Maus, Joystick vom AVR ---------------- */
static const uint8_t keymap[128] = {
    [0x01] = KEY_ESCAPE, [0x02] = '1', '2', '3', '4', '5', '6', '7', '8', '9', '0', KEY_MINUS, KEY_EQUALS, KEY_BACKSPACE, KEY_TAB,
    [0x10] = 'q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p', '[', ']', KEY_ENTER, KEY_FIRE,
    [0x1E] = 'a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l', ';', '\'', '`', KEY_RSHIFT, '\\',
    [0x2C] = 'y', 'x', 'c', 'v', 'b', 'n', 'm', KEY_STRAFE_L, KEY_STRAFE_R, '/', KEY_RSHIFT,   /* deutsches Y liegt auf 0x2C */
    [0x38] = KEY_RALT, KEY_USE, KEY_CAPSLOCK, KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10,
    [0x47] = KEY_HOME, [0x48] = KEY_UPARROW, [0x4A] = KEY_MINUS, [0x4B] = KEY_LEFTARROW, [0x4D] = KEY_RIGHTARROW, [0x4E] = KEY_EQUALS,
    [0x50] = KEY_DOWNARROW, [0x52] = KEY_INS, [0x53] = KEY_DEL, [0x72] = KEY_ENTER };
static uint16_t kq[64]; static unsigned kw, kr;
static int show_fps, mdx, mbtn, mnew, joy;
extern boolean menuactive;
static void key(int down, int k) { if (k && kw - kr < 64) kq[kw++ & 63] = down << 8 | k; }
static void kbd_poll(void) {
    static int head, need, n; static uint8_t pk[8]; uint32_t v;
    while ((v = KBD) & 256) {
        v &= 255;
        if (need) {
            pk[n++] = v; if (--need) continue;
            if (head >= 0xF8 && head <= 0xFB) {
                int b = head >> 1 & 1, r = head & 1;
                mdx += (int8_t)pk[0]; mnew = 1;
                if (r != (mbtn >> 1)) key(r, KEY_USE);
                mbtn = b | r << 1;
            } else if (head >= 0xFE) {                      /* 0 hoch, 1 runter, 2 links, 3 rechts, 7 Feuer */
                static const uint8_t jk[4] = { KEY_UPARROW, KEY_DOWNARROW, KEY_LEFTARROW, KEY_RIGHTARROW };
                int c = v ^ joy; joy = v;
                for (int i = 0; i < 4; i++) if (c >> i & 1) key(v >> i & 1, jk[i]);
                if (c & 128) { key(v >> 7, KEY_FIRE); if (menuactive || !(v >> 7)) key(v >> 7, KEY_ENTER); }
            }
            continue;
        }
        if (v >= 0xF6) { static const uint8_t len[10] = { 7, 5, 2, 2, 2, 2, 6, 2, 1, 1 }; head = v; need = len[v - 0xF6]; n = 0; continue; }
        if (v == 0x66) show_fps ^= 1;                       /* Ziffernblock * : Bilder je Sekunde */
        key(v < 128, keymap[v & 127]);
    }
}
int DG_GetKey(int *pressed, unsigned char *k) {
    kbd_poll();
    if (kr == kw) return 0;
    *pressed = kq[kr & 63] >> 8; *k = kq[kr & 63]; kr++; return 1;
}
void DG_Init(void) {}
void DG_DrawFrame(void) {}
void DG_SetWindowTitle(const char *t) { (void)t; }

/* ---------------- Bild (ersetzt i_video.c) ---------------- */
byte *I_VideoBuffer; boolean screenvisible = true, screensaver_mode = false; int usegamma = 0, usemouse = 1;
float mouse_acceleration = 2.0; int mouse_threshold = 10;
static int page; static byte pal[768];
extern void I_InitInput(void); extern void I_GetEvent(void);

void I_InitGraphics(void) {
    I_VideoBuffer = Z_Malloc(SCREENWIDTH * SCREENHEIGHT, PU_STATIC, NULL);
    memset(I_VideoBuffer, 0, SCREENWIDTH * SCREENHEIGHT);
    for (int i = 0; i < 32768; i++) FRAME(0)[i] = 0;
    page = 0; VIDEO = 1; I_InitInput();
}
void I_ShutdownGraphics(void) { VIDEO = 0; }
void I_StartFrame(void) {}
void I_StartTic(void) {
    static int last;
    I_GetEvent();
    if (mnew || last != (mbtn & 1)) {
        event_t e = { ev_mouse, mbtn & 1, mdx * 4, 0, 0 };
        mdx = 0; mnew = 0; last = mbtn & 1; D_PostEvent(&e);
    }
}
void I_UpdateNoBlit(void) {}
static void digit(volatile uint32_t *f, int x, int d) {     /* 4 x 5 Punkte, doppelt hoch */
    static const uint16_t g[10] = { 075557, 026227, 071747, 071717, 055711, 074717, 074757, 071111, 075757, 075717 };
    for (int y = 0; y < 10; y++) { int b = g[d] >> (12 - y / 2 * 3) & 7; f[y * 80 + 80 + x] = (b & 4 ? 4 : 0) | (b & 2 ? 4 << 8 : 0) | (b & 1 ? 4 << 16 : 0); }
}
static int frames, fps, skip;
void I_FinishUpdate(void) {
    static uint32_t t0; uint32_t t = MILLIS;
    frames++;
    if (t - t0 >= 1000) { fps = (frames * 1000 + (t - t0) / 2) / (t - t0); frames = 0; t0 = t; }
    if (sim) { static uint32_t c0; uint32_t c = CYCLES; SIMOUT = 0x40000000 | (c - c0); c0 = c; }
    if (skip) { uint32_t q = 0, *w = (uint32_t *)I_VideoBuffer; for (int i = 0; i < 16000; i++) q = q * 31 + w[i]; printf("B%08x\n", (unsigned)q); SIMOUT = 0x30000000; }
    else while ((VIDEO >> 1 & 1) != (uint32_t)page) ;            /* letzter Seitenwechsel schon sichtbar? */
    page ^= 1;
    volatile uint32_t *d = FRAME(page); const uint32_t *s = (const uint32_t *)I_VideoBuffer;
    for (int i = 0; i < 16000; i += 8, d += 8, s += 8) {
        uint32_t a = s[0], b = s[1], c = s[2], e = s[3], f = s[4], g = s[5], h = s[6], j = s[7];
        d[0] = a; d[1] = b; d[2] = c; d[3] = e; d[4] = f; d[5] = g; d[6] = h; d[7] = j;
    }
    if (show_fps) { digit(FRAME(page), 0, fps / 10 % 10); digit(FRAME(page), 1, fps % 10); }
    VIDEO = 1 | page << 1;
    if (sim) SIMOUT = 0x20000000;
}
void I_ReadScreen(byte *s) { memcpy(s, I_VideoBuffer, SCREENWIDTH * SCREENHEIGHT); }
void I_SetPalette(byte *p) {
    for (int i = 0; i < 256; i++, p += 3) {
        uint32_t r = pal[i * 3] = gammatable[usegamma][p[0]], g = pal[i * 3 + 1] = gammatable[usegamma][p[1]], b = pal[i * 3 + 2] = gammatable[usegamma][p[2]];
        PALETTE[i] = r << 16 | g << 8 | b;
    }
}
int I_GetPaletteIndex(int r, int g, int b) {
    int best = 0, bd = 1 << 30;
    for (int i = 0; i < 256; i++) { int x = r - pal[i * 3], y = g - pal[i * 3 + 1], z = b - pal[i * 3 + 2], d = x * x + y * y + z * z; if (d < bd) { bd = d; best = i; } }
    return best;
}
void I_BeginRead(void) {} void I_EndRead(void) {}
void I_SetWindowTitle(char *t) { (void)t; }
void I_GraphicsCheckCommandLine(void) {}
void I_SetGrabMouseCallback(grabmouse_callback_t f) { (void)f; }
void I_EnableLoadingDisk(void) {}
void I_BindVideoVariables(void) {}
void I_DisplayFPSDots(boolean on) { (void)on; }
void I_CheckIsScreensaver(void) {}

/* Nur fuer Messungen in der Simulation: "-skip n" rechnet n Spieltakte ohne Bild
   und laesst die Einblendungen weg */
extern boolean nodrawers; extern int gametic;
int __real_wipe_ScreenWipe(int, int, int, int, int, int);
int __wrap_wipe_ScreenWipe(int n, int x, int y, int w, int h, int t) { return skip ? 1 : __real_wipe_ScreenWipe(n, x, y, w, h, t); }

/* ---------------- Start ---------------- */
void main(uint32_t size) {
    static char *argv[24] = { "doom", "-iwad", "game.wad", "-mb", "12", "-nogui" }; int argc = 6;
    sim = INFO & 1; wad_size = size; LED = 2;
    strcpy(fs[0].name, "game.wad"); fs[0].d = (uint8_t *)WAD_BASE; fs[0].len = fs[0].cap = size;
    for (int i = 0; i < 1200; i++) TEXT[i] = 0;
    if (sim) { char *p = (char *)0x43EFFE00; while (*p && argc < 23) { argv[argc++] = p; while (*p > ' ') p++; while (*p == ' ') *p++ = 0; } }
    I_AtExit(reboot, false);
    for (int i = 1; i < argc - 1; i++) if (!strcmp(argv[i], "-skip")) { skip = atoi(argv[i + 1]); nodrawers = true; }
    doomgeneric_Create(argc, argv);
    for (;;) {
        if (skip) {
            static uint32_t c0; if (gametic % 10 == 0) { uint32_t c = CYCLES; printf("T%d %u\n", gametic, (unsigned)(c - c0) / 10); c0 = CYCLES; }
            nodrawers = gametic < skip;
        }
        doomgeneric_Tick();
    }
}
