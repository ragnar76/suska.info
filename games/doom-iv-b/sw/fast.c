/* Schnellere Fassungen der meistbenutzten Routinen fuer den RISC-V-Core, GPL 2.
   sw/build.sh macht die Originale "weak", diese hier treten an ihre Stelle. */
#include <stdint.h>
#include "doomdef.h"
#include "r_local.h"
#include "m_fixed.h"
#include <stdlib.h>
#include "r_sky.h"
#include "w_wad.h"
#include "i_video.h"
#include "i_system.h"
#include "hw.h"
#define likely(x) __builtin_expect(!!(x), 1)
extern byte *ylookup[]; extern int columnofs[], spanstart[], viewwindowx;


extern short **texturecolumnlump; extern unsigned short **texturecolumnofs; extern byte **texturecomposite; extern int *texturewidthmask;
extern void R_GenerateComposite(int tex);

static inline fixed_t mul(fixed_t a, fixed_t b) { return (int64_t)a * b >> 16; }

/* Auftraege an das Zeichenwerk (rtl/draw.vhd) */
enum { K_COLUMN = 0, K_SPAN = 1 << 28, K_FLUSH = 2 << 28, K_SHOW = 3 << 28 };
static inline void job(uint32_t a, uint32_t b, uint32_t c, uint32_t d) { DRAWQ[0] = a; DRAWQ[1] = b; DRAWQ[2] = c; DRAWQ[3] = d; }
static inline uint32_t tex(const byte *src, const lighttable_t *map) { return ((uint32_t)src & 0x03FFFFFF) | (uint32_t)(map - colormaps) >> 8 << 26; }
static inline uint32_t at(int x, int y) { return ylookup[y] + columnofs[x] - I_VideoBuffer; }
void draw_show(void) { job(0, K_SHOW, 0, 0); }
void draw_column(const byte *src, uint32_t dst, int n) { job((uint32_t)src & 0x03FFFFFF, dst | (n - 1) << 16, 0, 1 << 25); }

static inline void column(int x, int yl, int yh, const byte *src, uint32_t map, fixed_t mid, uint32_t iscale) {
    job(((uint32_t)src & 0x03FFFFFF) | map, at(x, yl) | (yh - yl) << 16, (uint32_t)(mid + (yl - centery) * iscale) << 9, iscale << 9);
}
void R_DrawColumn(void) {
    if (dc_yh >= dc_yl) column(dc_x, dc_yl, dc_yh, dc_source, tex(0, dc_colormap), dc_texturemid, dc_iscale);
}
void R_DrawColumnLow(void) {
    if (dc_yh < dc_yl) return;
    column(dc_x * 2, dc_yl, dc_yh, dc_source, tex(0, dc_colormap), dc_texturemid, dc_iscale);
    column(dc_x * 2 + 1, dc_yl, dc_yh, dc_source, tex(0, dc_colormap), dc_texturemid, dc_iscale);
}
static inline uint32_t pack(fixed_t x, fixed_t y) { return ((uint32_t)x << 10 & 0xFFFF0000u) | (y >> 6 & 0xFFFF); }
void R_DrawSpan(void) {
    job(tex(ds_source, ds_colormap), K_SPAN | at(ds_x1, ds_y) | (ds_x2 - ds_x1) << 16, pack(ds_xfrac, ds_yfrac), pack(ds_xstep, ds_ystep));
}
void R_DrawSpanLow(void) {
    job(tex(ds_source, ds_colormap), K_SPAN | at(ds_x1 * 2, ds_y) | ((ds_x2 - ds_x1) * 2 + 1) << 16, pack(ds_xfrac, ds_yfrac), pack(ds_xstep >> 1, ds_ystep >> 1));
}
/* vor jedem Bild: Farbtabellen einmal laden, Textur-Cache leeren */
void __real_R_RenderPlayerView(player_t *p);
void __wrap_R_RenderPlayerView(player_t *p) {
    static int ready;
    if (!ready) { const uint32_t *s = (const uint32_t *)colormaps; for (int i = 0; i < 34 * 64; i++) DRAWMAP[i] = s[i]; ready = 1; }
    job(0, K_FLUSH, 0, 0);
    __real_R_RenderPlayerView(p);
}

/* zusammengesetzte Texturen entstehen im Zonenspeicher: dabei darf das
   Zeichenwerk nichts mehr daraus lesen */
static __attribute__((noinline)) void composite(int t) {
    while (VIDEO & 4) ;
    R_GenerateComposite(t);
    job(0, K_FLUSH, 0, 0);
}
static inline const byte *getcol(int t, int col) {
    col &= texturewidthmask[t];
    int lump = texturecolumnlump[t][col], ofs = texturecolumnofs[t][col];
    if (lump > 0) return (const byte *)WAD_BASE + lumpinfo[lump].position + ofs;
    if (!texturecomposite[t]) composite(t);
    return texturecomposite[t] + ofs;
}
byte *R_GetColumn(int t, int col) { return (byte *)getcol(t, col); }

/* ---------------- Waende ---------------- */
extern int rw_x, rw_stopx, toptexture, bottomtexture, midtexture; extern boolean segtextured, markfloor, markceiling, maskedtexture;
extern angle_t rw_centerangle; extern fixed_t rw_offset, rw_distance, rw_scale, rw_scalestep, rw_midtexturemid, rw_toptexturemid, rw_bottomtexturemid;
extern fixed_t pixhigh, pixlow, pixhighstep, pixlowstep, topfrac, topstep, bottomfrac, bottomstep; extern lighttable_t **walllights; extern short *maskedtexturecol;
#define HB 12
void R_RenderSegLoop(void) {
    int x = rw_x, stop = rw_stopx, mid = midtexture, top = toptexture, bot = bottomtexture, mf = markfloor, mc = markceiling, tx = segtextured;
    fixed_t scale = rw_scale, tf = topfrac, bf = bottomfrac, ph = pixhigh, pl = pixlow;
    const fixed_t sstep = rw_scalestep, ts = topstep, bs = bottomstep, dist = rw_distance, off = rw_offset;
    const angle_t ca = rw_centerangle; visplane_t *const cp = ceilingplane, *const fp = floorplane; lighttable_t **const wl = walllights;
    short *cc = ceilingclip + x, *fc = floorclip + x; short *const mtc = maskedtexture ? maskedtexturecol : 0;
    const lighttable_t *const cms = colormaps; byte *const *const yt = ylookup; const uint32_t cx = columnofs[0] - (uint32_t)I_VideoBuffer, cyy = centery;
    void (*const cf)(void) = colfunc; const int fast = cf == R_DrawColumn;
#define DRAW(T, yl_, yh_, tm) do { const byte *s_ = getcol(T, tc); \
        if (likely(fast)) { if (yh_ >= yl_) job(((uint32_t)s_ & 0x03FFFFFF) | map, ((uint32_t)yt[yl_] + cx + x) | (yh_ - yl_) << 16, (uint32_t)(tm + (yl_ - cyy) * isc) << 9, isc << 9); } \
        else { dc_x = x; dc_yl = yl_; dc_yh = yh_; dc_source = (byte *)s_; dc_texturemid = tm; dc_iscale = isc; dc_colormap = cm; cf(); } } while (0)
    for (; x < stop; x++, cc++, fc++) {
        int c = *cc, f = *fc, yl = (tf + (1 << HB) - 1) >> HB, yh, a, b, tc = 0; uint32_t isc = 0, map = 0; lighttable_t *cm = 0;
        if (tx) DIVR = scale;                               /* rechnet im Hintergrund */
        if (yl <= c) yl = c + 1;
        if (mc) { a = c + 1; b = yl - 1; if (b >= f) b = f - 1; if (a <= b) { cp->top[x] = a; cp->bottom[x] = b; } }
        yh = bf >> HB; if (yh >= f) yh = f - 1;
        if (mf) { a = yh + 1; b = f - 1; if (a <= c) a = c + 1; if (a <= b) { fp->top[x] = a; fp->bottom[x] = b; } }
        if (tx) {
            tc = (off - mul(finetangent[(ca + xtoviewangle[x]) >> ANGLETOFINESHIFT], dist)) >> FRACBITS;
            unsigned i = (unsigned)scale >> LIGHTSCALESHIFT; if (i >= MAXLIGHTSCALE) i = MAXLIGHTSCALE - 1;
            cm = wl[i]; map = (uint32_t)(cm - cms) >> 8 << 26; isc = DIVR;
        }
        if (mid) {
            DRAW(mid, yl, yh, rw_midtexturemid);
            *cc = viewheight; *fc = -1;
        } else {
            if (top) {
                int m = ph >> HB; ph += pixhighstep; if (m >= f) m = f - 1;
                if (m >= yl) { DRAW(top, yl, m, rw_toptexturemid); c = m; } else c = yl - 1;
                *cc = c;
            } else if (mc) *cc = c = yl - 1;
            if (bot) {
                int m = (pl + (1 << HB) - 1) >> HB; pl += pixlowstep; if (m <= c) m = c + 1;
                if (m <= yh) { DRAW(bot, m, yh, rw_bottomtexturemid); *fc = m; } else *fc = yh + 1;
            } else if (mf) *fc = yh + 1;
            if (mtc) mtc[x] = tc;
        }
        scale += sstep; tf += ts; bf += bs;
    }
    rw_x = x; rw_scale = scale; topfrac = tf; bottomfrac = bf; pixhigh = ph; pixlow = pl;
}

/* ---------------- Boden, Decke, Himmel ---------------- */
extern fixed_t planeheight, yslope[], distscale[], basexscale, baseyscale, cachedheight[], cacheddistance[], cachedxstep[], cachedystep[]; extern lighttable_t **planezlight;
extern int firstflat, *flattranslation, skyflatnum, skytexture, skytexturemid; extern fixed_t pspriteiscale; extern visplane_t visplanes[], *lastvisplane;
static inline void span(int y, int x1, int x2, fixed_t ph, lighttable_t **zl) {
    fixed_t dist, xs, ys, len; uint32_t an; lighttable_t *cm;
    if (ph != cachedheight[y]) {
        cachedheight[y] = ph; dist = cacheddistance[y] = mul(ph, yslope[y]);
        xs = cachedxstep[y] = mul(dist, basexscale); ys = cachedystep[y] = mul(dist, baseyscale);
    } else { dist = cacheddistance[y]; xs = cachedxstep[y]; ys = cachedystep[y]; }
    len = mul(dist, distscale[x1]); an = (viewangle + xtoviewangle[x1]) >> ANGLETOFINESHIFT;
    fixed_t xf = viewx + mul(finecosine[an], len), yf = -viewy - mul(finesine[an], len);
    if (fixedcolormap) cm = fixedcolormap;
    else { unsigned i = (unsigned)dist >> LIGHTZSHIFT; if (i >= MAXLIGHTZ) i = MAXLIGHTZ - 1; cm = zl[i]; }
    if (likely(spanfunc == R_DrawSpan)) job(tex(ds_source, cm), K_SPAN | at(x1, y) | (x2 - x1) << 16, pack(xf, yf), pack(xs, ys));
    else { ds_y = y; ds_x1 = x1; ds_x2 = x2; ds_xfrac = xf; ds_yfrac = yf; ds_xstep = xs; ds_ystep = ys; ds_colormap = cm; spanfunc(); }
}
void R_DrawPlanes(void) {
    if (lastvisplane - visplanes > 384) I_Error("R_DrawPlanes: visplane overflow");
    for (visplane_t *pl = visplanes; pl < lastvisplane; pl++) {
        int x = pl->minx, stop = pl->maxx + 1;
        if (x >= stop) continue;
        if (pl->picnum == skyflatnum) {
            dc_iscale = pspriteiscale >> detailshift; dc_colormap = colormaps; dc_texturemid = skytexturemid;
            for (; x < stop; x++) {
                dc_yl = pl->top[x]; dc_yh = pl->bottom[x];
                if (dc_yl <= dc_yh) { dc_x = x; dc_source = (byte *)getcol(skytexture, (viewangle + xtoviewangle[x]) >> ANGLETOSKYSHIFT); colfunc(); }
            }
            continue;
        }
        ds_source = (byte *)WAD_BASE + lumpinfo[firstflat + flattranslation[pl->picnum]].position;
        fixed_t ph = planeheight = abs(pl->height - viewz);
        int light = (pl->lightlevel >> LIGHTSEGSHIFT) + extralight;
        if (light >= LIGHTLEVELS) light = LIGHTLEVELS - 1; if (light < 0) light = 0;
        lighttable_t **zl = planezlight = zlight[light];
        pl->top[stop] = 0xff; pl->top[x - 1] = 0xff;
        unsigned t1 = pl->top[x - 1]; int b1 = pl->bottom[x - 1];
        for (; x <= stop; x++) {
            int t2 = pl->top[x], b2 = pl->bottom[x], t = t1, b = b1, u = t2, v = b2;
            while (t < u && t <= b) { span(t, spanstart[t], x - 1, ph, zl); t++; }
            while (b > v && b >= t) { span(b, spanstart[b], x - 1, ph, zl); b--; }
            while (u < t && u <= v) spanstart[u++] = x;
            while (v > b && v >= u) spanstart[v--] = x;
            t1 = t2; b1 = b2;
        }
    }
}

/* ---------------- Figuren und durchsichtige Waende ---------------- */
extern short *mfloorclip, *mceilingclip; extern fixed_t spryscale, sprtopscreen;
void R_DrawMaskedColumn(column_t *col) {
    const fixed_t base = dc_texturemid, sc = spryscale, tp = sprtopscreen; const int x = dc_x, fl = mfloorclip[x], ce = mceilingclip[x];
    const int fast = colfunc == R_DrawColumn; const uint32_t map = fast ? tex(0, dc_colormap) : 0, isc = dc_iscale;
    const byte *p = (const byte *)col; int td;
    while ((td = p[0]) != 0xff) {
        int len = p[1]; fixed_t t = tp + sc * td; int yl = (t + FRACUNIT - 1) >> FRACBITS, yh = (t + sc * len - 1) >> FRACBITS;
        if (yh >= fl) yh = fl - 1; if (yl <= ce) yl = ce + 1;
        if (yl <= yh) {
            fixed_t m = base - (td << FRACBITS);
            if (fast) column(x, yl, yh, p + 3, map, m, isc);
            else { dc_yl = yl; dc_yh = yh; dc_source = (byte *)p + 3; dc_texturemid = m; colfunc(); }
        }
        p += len + 4;
    }
    dc_texturemid = base;
}

/* 48 durch 32 Bit mit dem Divisionswerk (rtl/soc.vhd) */
fixed_t FixedDiv(fixed_t a, fixed_t b) {
    uint32_t n = a < 0 ? -(uint32_t)a : a, d = b < 0 ? -(uint32_t)b : b, q;
    if ((n >> 14) >= d) return (a ^ b) < 0 ? INT32_MIN : INT32_MAX;
    DIVH = n >> 16; DIVL = n << 16; DIVD = d; q = DIVR;
    return (a ^ b) < 0 ? -(int32_t)q : (int32_t)q;
}
