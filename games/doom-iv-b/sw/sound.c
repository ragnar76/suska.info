/* Ton fuer Doom auf der Suska-IV-B, GPL 2.
   Effekte: acht Kanaele werden im Interrupt in den Ringspeicher gemischt.
   Musik: MUS und MIDI, gespielt auf dem FM-Synthesizer (rtl/sound.vhd) mit
   den Instrumenten aus dem WAD-Eintrag GENMIDI. */
#include <stdio.h>
#include <string.h>
#include <math.h>
#include "hw.h"
#include "doomtype.h"
#include "i_sound.h"
#include "w_wad.h"
#include "z_zone.h"

#define SOUND   REG(0x8001002C)
#define IRQACK  REG(0x80010030)
#define RING    ((volatile uint32_t *)0x80014000)
#define OPA     ((volatile uint32_t *)0x80015000)
#define OPB     ((volatile uint32_t *)0x80015100)
#define CHN     ((volatile uint32_t *)0x80015200)
#define CPU_KHZ 64500u
#define LEAD    220                     /* Vorlauf im Ring: 20 ms */

static uint32_t lock(void) { uint32_t o; asm volatile(".option push\n.option arch, +zicsr\ncsrrci %0, mstatus, 8\n.option pop" : "=r"(o)); return o & 8; }
static void unlock(uint32_t o) { asm volatile(".option push\n.option arch, +zicsr\ncsrs mstatus, %0\n.option pop" :: "r"(o)); }

/* ---------------- Effekte ---------------- */
typedef struct { const uint8_t *p; uint32_t pos, step, end; int l, r; } sfx_t;      /* pos 20.12 */
static sfx_t sfx[8]; static uint32_t wpos;
static void mix(void) {
    uint32_t r = SOUND, n = (r + LEAD - wpos) & 1023;
    if (n > LEAD) { wpos = r; n = LEAD; }                   /* aus dem Tritt: neu aufsetzen */
    while (n--) {
        int l = 0, q = 0;
        for (sfx_t *c = sfx; c < sfx + 8; c++) if (c->p) {
            const uint8_t *q8 = c->p + (c->pos >> 12);
            int s = c->step > 4096 ? ((q8[0] + q8[1]) >> 1) - 128 : q8[0] - 128;   /* 22 kHz: mitteln */
            l += s * c->l; q += s * c->r;
            if ((c->pos += c->step) >= c->end) c->p = 0;
        }
        if (l > 32767) l = 32767; else if (l < -32768) l = -32768;
        if (q > 32767) q = 32767; else if (q < -32768) q = -32768;
        RING[wpos] = (uint32_t)q << 16 | (l & 0xFFFF); wpos = (wpos + 1) & 1023;
    }
}

/* ---------------- Synthesizer ---------------- */
#define NV 18
typedef struct { uint8_t trem, att, sus, wave, scale, level; } gop_t;
typedef struct { gop_t m; uint8_t fb; gop_t c; uint8_t unused; uint8_t base[2]; } gvoice_t;
typedef struct { uint8_t flags[2], fine, fixed; gvoice_t v[2]; } ginstr_t;
static const ginstr_t *gen;
typedef struct { const ginstr_t *ins; uint8_t vol, expr, pan, prog; int bend; } chan_t;
static chan_t ch[16];
typedef struct { uint8_t on, mc, note, vel, which; uint32_t age; const ginstr_t *ins; int pitch; uint32_t word; } voice_t;
static voice_t vo[NV];
static uint16_t fnum[768]; static uint8_t vatt[128]; static uint32_t age; static int mgain;

static void set_pitch(int i) {
    voice_t *v = &vo[i]; int p = v->pitch + ch[v->mc].bend, oct;
    if (p < 0) p = 0;
    oct = p / 768; p %= 768; if (oct > 7) oct = 7;
    v->word = (v->word & ~0x1FFFu) | oct << 10 | fnum[p];
}
static int ksl(int bits, uint32_t w) {
    static const uint8_t rom[16] = { 0, 32, 40, 45, 48, 51, 53, 55, 56, 58, 59, 60, 61, 62, 63, 64 };
    static const uint8_t sh[4] = { 8, 1, 2, 0 };
    int k = rom[w >> 6 & 15] * 4 - ((8 - (w >> 10 & 7)) << 5);
    return k > 0 ? k >> sh[bits >> 6] : 0;
}
static void set_level(int i) {
    voice_t *v = &vo[i]; const gvoice_t *g = &v->ins->v[v->which]; chan_t *c = &ch[v->mc];
    int a = vatt[v->vel] + vatt[c->vol] + vatt[c->expr], m, k;
    m = (g->m.level & 63) * 4 + ksl(g->m.scale, v->word) + (g->fb & 1 ? a : 0);
    k = (g->c.level & 63) * 4 + ksl(g->c.scale, v->word) + a;
    OPB[i * 2] = m > 511 ? 511 : m; OPB[i * 2 + 1] = k > 511 ? 511 : k;
}
static uint32_t opword(const gop_t *o) {
    return (o->sus & 15) | (o->sus >> 4) << 4 | (o->att & 15) << 8 | (o->att >> 4) << 12 | (o->trem & 15) << 16
         | (o->trem >> 4 & 1) << 20 | (o->trem >> 5 & 1) << 21 | (o->trem >> 6 & 1) << 22 | (uint32_t)(o->trem >> 7) << 23 | (uint32_t)(o->wave & 3) << 24;
}
static uint32_t panbits(int p) { return p < 40 ? 1u << 18 : p > 88 ? 1u << 19 : 3u << 18; }
static void voice_off(int i) { vo[i].on = 0; vo[i].age = ++age; vo[i].word &= ~(1u << 13); CHN[i] = vo[i].word; }
static void voice_on(int mc, int note, int vel, const ginstr_t *in, int which) {
    int b = -1, i, n; const gvoice_t *g = &in->v[which];
    for (i = 0; i < NV; i++) if (!vo[i].on && (b < 0 || vo[i].age < vo[b].age)) b = i;
    if (b < 0) {
        if (which) return;                                  /* Zweitstimme ist verzichtbar */
        for (b = 0, i = 1; i < NV; i++) if (vo[i].which > vo[b].which || (vo[i].which == vo[b].which && vo[i].age < vo[b].age)) b = i;
    }
    voice_t *v = &vo[b];
    n = in->flags[0] & 1 ? in->fixed : note; 
    if (!(in->flags[0] & 1)) n += (int16_t)(g->base[0] | g->base[1] << 8);
    while (n < 0) n += 12;
    while (n > 95 + 12) n -= 12;
    v->on = 1; v->mc = mc; v->note = note; v->vel = vel; v->which = which; v->ins = in; v->age = ++age;
    v->pitch = n * 64 + (which ? in->fine - 128 : 0);
    v->word = ((v->word ^ 1u << 20) & 1u << 20) | 1u << 13 | (g->fb >> 1 & 7) << 14 | (g->fb & 1) << 17 | panbits(ch[mc].pan);
    set_pitch(b); OPA[b * 2] = opword(&g->m); OPA[b * 2 + 1] = opword(&g->c); set_level(b); CHN[b] = v->word;
}
static void note_off(int mc, int note) { for (int i = 0; i < NV; i++) if (vo[i].on && vo[i].mc == mc && vo[i].note == note) voice_off(i); }
static void all_off(void) { for (int i = 0; i < NV; i++) if (vo[i].on) voice_off(i); }
static void note_on(int mc, int note, int vel) {
    const ginstr_t *in = ch[mc].ins;
    if (!vel) { note_off(mc, note); return; }
    if (mc == 9) { if (note < 35 || note > 81) return; in = gen + 128 + note - 35; }
    note_off(mc, note);
    voice_on(mc, note, vel, in, 0);
    if (in->flags[0] & 4) voice_on(mc, note, vel, in, 1);
}
static void bend(int mc, int b) { ch[mc].bend = b; for (int i = 0; i < NV; i++) if (vo[i].on && vo[i].mc == mc) { set_pitch(i); CHN[i] = vo[i].word; } }
static void control(int mc, int n, int v) {
    chan_t *c = &ch[mc]; v &= 127;
    if (n == 7) c->vol = v; else if (n == 11) c->expr = v; else if (n == 10) c->pan = v;
    else if (n == 120 || n == 123) { for (int i = 0; i < NV; i++) if (vo[i].on && vo[i].mc == mc) voice_off(i); return; }
    else if (n == 121) { c->expr = 127; bend(mc, 0); } else return;
    for (int i = 0; i < NV; i++) if (vo[i].on && vo[i].mc == mc) { set_level(i); if (n == 10) { vo[i].word = (vo[i].word & ~(3u << 18)) | panbits(v); CHN[i] = vo[i].word; } }
}
static void program(int mc, int p) { ch[mc].prog = p & 127; ch[mc].ins = gen + (p & 127); }

/* ---------------- Notenleser ---------------- */
#define MAXTRK 32
typedef struct { const uint8_t *p, *e; uint32_t next; uint8_t run, done; } trk_t;
static struct { const uint8_t *d; uint32_t len; int mus, playing, loop, ntrk, div; uint32_t now, tempo, lastc; uint64_t acc; trk_t t[MAXTRK]; } sg;

static uint8_t mvel[16];
static uint32_t be(const uint8_t *p, int n) { uint32_t v = 0; while (n--) v = v << 8 | *p++; return v; }
static uint32_t vlq(trk_t *t) { uint32_t v = 0, b; do { b = t->p < t->e ? *t->p++ : 0; v = v << 7 | (b & 127); } while (b & 128); return v; }
static int song_start(void) {
    const uint8_t *d = sg.d, *e = d + sg.len;
    for (int i = 0; i < 16; i++) { ch[i] = (chan_t){ gen, 100, 127, 64, 0, 0 }; mvel[i] = 100; }
    sg.now = 0; sg.acc = 0; sg.ntrk = 0; sg.lastc = CYCLES;
    if (sg.len > 16 && !memcmp(d, "MUS\x1a", 4)) {
        sg.mus = 1; sg.ntrk = 1; sg.t[0] = (trk_t){ d + (d[6] | d[7] << 8), e, 0, 0, 0 };
        sg.div = 1; sg.tempo = 1000000 / 140; return 1;
    }
    if (sg.len < 22 || memcmp(d, "MThd", 4)) return 0;
    sg.mus = 0; sg.div = be(d + 12, 2); sg.tempo = 500000; d += 8 + be(d + 4, 4);
    while (d + 8 <= e && sg.ntrk < MAXTRK) {
        uint32_t n = be(d + 4, 4); const uint8_t *s = d + 8; if (n > (uint32_t)(e - s)) n = e - s;
        if (!memcmp(d, "MTrk", 4)) { trk_t *t = &sg.t[sg.ntrk++]; *t = (trk_t){ s, s + n, 0, 0, 0 }; t->next = vlq(t); }
        d = s + n;
    }
    return sg.ntrk > 0 && sg.div > 0 && sg.div < 32768;
}
static void mus_event(trk_t *t) {                           /* alle Ereignisse eines Zeitpunkts */
    static const uint8_t ctl[10] = { 0, 0, 1, 7, 10, 11, 91, 93, 64, 67 };
    int b, c, x;
    do {
        if (t->p >= t->e) { t->done = 1; return; }
        b = *t->p++; c = b & 15; c = c == 15 ? 9 : c == 9 ? 15 : c;
        switch (b >> 4 & 7) {
        case 0: note_off(c, *t->p++ & 127); break;
        case 1: x = *t->p++; if (x & 128) mvel[c] = *t->p++ & 127; note_on(c, x & 127, mvel[c]); break;
        case 2: bend(c, *t->p++ - 128); break;
        case 3: x = *t->p++; if (x == 10 || x == 11) control(c, 123, 0); else if (x == 14) control(c, 121, 0); break;
        case 4: x = *t->p++; if (x == 0) program(c, *t->p++); else if (x < 10) control(c, ctl[x], *t->p++); else t->p++; break;
        case 6: t->done = 1; return;
        default: t->p++;
        }
    } while (!(b & 128));
    t->next += vlq(t);
}
static void midi_event(trk_t *t) {
    if (t->p >= t->e) { t->done = 1; return; }
    int b = *t->p, c, x, y; uint32_t n;
    if (b & 128) t->p++; else b = t->run;
    if (b < 0xF0) {
        t->run = b; c = b & 15; x = *t->p++ & 127; y = (b >> 5) == 6 ? 0 : *t->p++ & 127;
        switch (b >> 4) {
        case 8: note_off(c, x); break;
        case 9: note_on(c, x, y); break;
        case 11: control(c, x, y); break;
        case 12: program(c, x); break;
        case 14: bend(c, ((y << 7 | x) - 8192) / 64); break;
        }
    } else if (b == 0xFF) {
        x = *t->p++; n = vlq(t);
        if (x == 0x2F) { t->done = 1; return; }
        if (x == 0x51) sg.tempo = be(t->p, 3);
        t->p += n;
    } else { n = vlq(t); t->p += n; }
    t->next += vlq(t);
}
static void music(void) {
    uint32_t c = CYCLES, d = c - sg.lastc; sg.lastc = c;
    if (!sg.playing) return;
    sg.acc += (uint64_t)d * sg.div;
    uint64_t lim = (uint64_t)sg.tempo * CPU_KHZ / 1000; int guard = 64, live = 0;
    while (sg.acc >= lim && guard--) { sg.acc -= lim; sg.now++; }
    for (int i = 0; i < sg.ntrk; i++) {
        trk_t *t = &sg.t[i]; int n = 2000;
        while (!t->done && t->next <= sg.now && n--) if (sg.mus) mus_event(t); else midi_event(t);
        live |= !t->done;
    }
    if (!live) { all_off(); if (!sg.loop || !song_start()) sg.playing = 0; }
}
static int ready;
void sound_irq(void) { IRQACK = 1; if (ready) { mix(); music(); } }
void sound_quiet(void) { lock(); ready = 0; SOUND = 0; }

/* ---------------- Anbindung an Doom ---------------- */
int use_libsamplerate; float libsamplerate_scale;           /* nur fuer die Einstellungsdatei */
static snddevice_t devs[] = { SNDDEVICE_SB, SNDDEVICE_ADLIB, SNDDEVICE_GENMIDI };

static boolean s_init(boolean pre) {
    (void)pre;
    if (ready) return true;
    for (int i = 0; i < 1024; i++) RING[i] = 0;
    for (int i = 0; i < 36; i++) { OPA[i] = 0xF; OPB[i] = 511; }
    for (int i = 0; i < NV; i++) CHN[i] = vo[i].word = 0;
    for (int i = 0; i < 768; i++) fnum[i] = lroundf(16.3515978f * /* die Tabelle GENMIDI rechnet mit Note 0 = C0 */ powf(2.0f, i / 768.0f) * 1048576.0f / 49768.5f);
    for (int i = 0; i < 128; i++) { float a = i ? -160.0f * log10f(i / 127.0f) : 255; vatt[i] = a > 255 ? 255 : (uint8_t)a; }
    wpos = (SOUND + LEAD) & 1023; SOUND = mgain << 8 | 1; ready = 1;
    asm volatile(".option push\n.option arch, +zicsr\ncsrw mie, %0\ncsrsi mstatus, 8\n.option pop" :: "r"(128));
    return true;
}
static void s_stop(int c) { if (c >= 0 && c < 8) sfx[c].p = 0; }
static void s_shutdown(void) { for (int i = 0; i < 8; i++) sfx[i].p = 0; }
static int s_lump(sfxinfo_t *s) { char b[9]; if (s->link) s = s->link; snprintf(b, 9, "ds%s", s->name); return W_CheckNumForName(b); }
static void s_update(void) {}
static void s_params(int c, int vol, int sep) {
    if (c < 0 || c > 7) return;
    sfx[c].l = vol * (254 - sep) / 127; sfx[c].r = vol * sep / 127;      /* Mitte = vol */
}
static int s_start(sfxinfo_t *s, int c, int vol, int sep) {
    if (c < 0 || c > 7 || s->lumpnum < 0) return -1;
    const uint8_t *d = W_CacheLumpNum(s->lumpnum, PU_STATIC); uint32_t n = W_LumpLength(s->lumpnum), rate, len;
    if (n < 40 || d[0] != 3 || d[1]) return -1;
    rate = d[2] | d[3] << 8; len = d[4] | d[5] << 8 | (uint32_t)d[6] << 16 | (uint32_t)d[7] << 24;
    if (len > n - 8 || len <= 48 || len > 1000000) return -1;
    sfx[c].p = 0; s_params(c, vol, sep);
    sfx[c].pos = 0; sfx[c].step = (rate << 12) / 11025; sfx[c].end = (len - 32) << 12;
    asm volatile("" ::: "memory"); sfx[c].p = d + 24;       /* zuletzt: ab jetzt spielt der Interrupt */
    return c;
}
static boolean s_playing(int c) { return c >= 0 && c < 8 && *(const uint8_t *volatile *)&sfx[c].p != 0; }
sound_module_t DG_sound_module = { devs, 3, s_init, s_shutdown, s_lump, s_update, s_params, s_start, s_stop, s_playing, NULL };

static boolean m_init(void) {
    int n = W_CheckNumForName("GENMIDI"); const char *g;
    if (n < 0 || W_LumpLength(n) < 8 + 175 * 36) { printf("NO GENMIDI, NO MUSIC\n"); return false; }
    g = W_CacheLumpNum(n, PU_STATIC); gen = (const ginstr_t *)(g + 8);
    return s_init(true);
}
static void m_stop(void) { uint32_t k = lock(); sg.playing = 0; all_off(); unlock(k); }
static void m_volume(int v) { mgain = v; if (ready) SOUND = mgain << 8 | 1; }
static void m_pause(void) { uint32_t k = lock(); sg.playing = 0; all_off(); unlock(k); }
static void m_resume(void) { if (sg.d) sg.playing = 1; }
static struct { const void *d; int len; } reg;
static void *m_register(void *d, int len) { reg.d = d; reg.len = len; return &reg; }
static void m_unregister(void *h) { (void)h; m_stop(); sg.d = 0; }
static void m_play(void *h, boolean loop) {
    if (!gen || !h) return;
    m_stop(); uint32_t k = lock();
    sg.d = reg.d; sg.len = reg.len; sg.loop = loop; sg.playing = song_start();
    unlock(k);
    if (!sg.playing) { printf("UNKNOWN MUSIC FORMAT\n"); sg.d = 0; }
}
static boolean m_playing(void) { return sg.playing; }
music_module_t DG_music_module = { devs, 3, m_init, m_stop, m_volume, m_pause, m_resume, m_register, m_unregister, m_play, m_stop, m_playing, NULL };
