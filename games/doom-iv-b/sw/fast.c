/* Schnellere Fassungen der meistbenutzten Routinen fuer den RISC-V-Core, GPL 2.
   sw/build.sh macht die Originale "weak", diese hier treten an ihre Stelle. */
#include <stdint.h>
#include "doomdef.h"
#include "r_local.h"
#include "m_fixed.h"
extern byte *ylookup[]; extern int columnofs[];

/* je zwei Bildpunkte verschraenkt, damit auf die Speicherzugriffe nicht gewartet wird */
void R_DrawColumn(void) {
    int n = dc_yh - dc_yl + 1;
    if (n <= 0) return;
    const byte *src = dc_source; const lighttable_t *map = dc_colormap;
    byte *d = ylookup[dc_yl] + columnofs[dc_x];
    uint32_t step = (uint32_t)dc_iscale << 9, f = (uint32_t)(dc_texturemid + (dc_yl - centery) * dc_iscale) << 9;
    if (n & 1) { *d = map[src[f >> 25]]; d += SCREENWIDTH; f += step; }
    for (n >>= 1; n; n--) {
        uint32_t a = f >> 25, b = (f + step) >> 25; f += 2 * step;
        a = src[a]; b = src[b]; a = map[a]; b = map[b];
        d[0] = a; d[SCREENWIDTH] = b; d += 2 * SCREENWIDTH;
    }
}
/* Boden und Decke: vier Bildpunkte als ein Wort schreiben */
void R_DrawSpan(void) {
    const byte *src = ds_source; const lighttable_t *map = ds_colormap;
    uint32_t p = ((uint32_t)ds_xfrac << 10 & 0xFFFF0000u) | (ds_yfrac >> 6 & 0xFFFF), s = ((uint32_t)ds_xstep << 10 & 0xFFFF0000u) | (ds_ystep >> 6 & 0xFFFF);
    byte *d = ylookup[ds_y] + columnofs[ds_x1]; int n = ds_x2 - ds_x1 + 1;
#define AT(q) ((q) >> 26 | ((q) >> 4 & 0xFC0))
    while (n > 0 && ((uintptr_t)d & 3)) { *d++ = map[src[AT(p)]]; p += s; n--; }
    for (; n >= 4; n -= 4, d += 4) {
        uint32_t a = src[AT(p)], b, c, e; p += s; b = src[AT(p)]; p += s; c = src[AT(p)]; p += s; e = src[AT(p)]; p += s;
        a = map[a]; b = map[b]; c = map[c]; e = map[e];
        *(uint32_t *)d = a | b << 8 | c << 16 | e << 24;
    }
    while (n-- > 0) { *d++ = map[src[AT(p)]]; p += s; }
}
/* 48 durch 32 Bit in zwei Schritten mit der 32-Bit-Division des Prozessors */
fixed_t FixedDiv(fixed_t a, fixed_t b) {
    uint32_t n = a < 0 ? -(uint32_t)a : a, d = b < 0 ? -(uint32_t)b : b, q, r;
    if ((n >> 14) >= d) return (a ^ b) < 0 ? INT32_MIN : INT32_MAX;
    if (d <= 0x10000) { q = n / d; r = n - q * d; q = (q << 16) + (r << 16) / d; }
    else {
        int k = 0; uint32_t x = d; if (!(x >> 24)) { k = 8; x <<= 8; } while (!(x >> 31)) { x <<= 1; k++; }
        uint32_t h = x >> 16, l = x & 0xFFFF, hi, lo;
        uint64_t u = (uint64_t)n << (16 + k); hi = u >> 32; lo = u;
        uint32_t q1 = hi / h, t = hi - q1 * h;
        while (q1 > 0xFFFF || q1 * l > (t << 16 | lo >> 16)) { q1--; t += h; if (t > 0xFFFF) break; }
        uint32_t m = (hi << 16 | lo >> 16) - q1 * x, q0 = m / h; t = m - q0 * h;
        while (q0 > 0xFFFF || q0 * l > (t << 16 | (lo & 0xFFFF))) { q0--; t += h; if (t > 0xFFFF) break; }
        q = (q1 << 16) + q0;
    }
    return (a ^ b) < 0 ? -(int32_t)q : (int32_t)q;
}
