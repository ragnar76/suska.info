/* Zusatz-WAD (PWAD) in die Spieldatei einfuegen, GPL 2.
   Doom sucht Figuren und Boeden nur im letzten Block S_START..S_END bzw.
   F_START..F_END. Darum kommen die aus der Zusatz-WAD in die Bloecke des Spiels. */
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <ctype.h>
#include "doomtype.h"
#include "w_wad.h"
#include "i_system.h"
#include "z_zone.h"
extern lumpinfo_t *lumpinfo; extern unsigned int numlumps;
unsigned int addon_first;                                   /* erster Eintrag der Zusatz-WAD, 0 = keine */
static int is(const lumpinfo_t *l, const char *n) { return !strncasecmp(l->name, n, 8); }
/* Blickrichtung r des Bildes f: 0 = gilt fuer alle */
static int pair(char f, char r, const char *n) {
    return (n[4] == f && (r == n[5] || r == '0' || n[5] == '0')) || (n[6] && n[6] == f && (r == n[7] || r == '0' || n[7] == '0'));
}
static int clash(const char *a, const char *b) {            /* zeigen beide dasselbe Bild? */
    return !strncasecmp(a, b, 4) && (pair(a[4], a[5], b) || (a[6] && pair(a[6], a[7], b)));
}
void __real_W_GenerateHashTable(void);
void __wrap_W_GenerateHashTable(void) {
    unsigned int n = numlumps, a = addon_first, i, k, o = 0;
    if (!a || a >= n) { __real_W_GenerateHashTable(); return; }
    addon_first = 0;
    char *kind = calloc(n, 1); lumpinfo_t *out = calloc(n, sizeof *out);   /* 1 Figur, 2 Boden, 4 entfaellt */
    if (!kind || !out) I_Error("Out of memory");
    for (int base = 0; base < 2; base++) {
        int in = 0;
        for (i = base ? a : 0; i < (base ? n : a); i++) {
            lumpinfo_t *l = &lumpinfo[i];
            if (is(l, "S_START") || is(l, "SS_START")) { in = 1; if (base) kind[i] = 4; }
            else if (is(l, "F_START") || is(l, "FF_START")) { in = 2; if (base) kind[i] = 4; }
            else if (is(l, "S_END") || is(l, "SS_END") || is(l, "F_END") || is(l, "FF_END")) { in = 0; if (base) kind[i] = 4; }
            else if (in && l->size > 0) kind[i] = in;
            else if (in && base) kind[i] = 4;               /* Zwischenmarken wie F1_START */
        }
    }
    for (i = a; i < n; i++) if (kind[i] == 1 || kind[i] == 2)
        for (k = 0; k < a; k++) if (kind[k] == kind[i] && (kind[i] == 1 ? clash(lumpinfo[k].name, lumpinfo[i].name) : !strncasecmp(lumpinfo[k].name, lumpinfo[i].name, 8))) {
            if (kind[i] == 2) { lumpinfo[k] = lumpinfo[i]; kind[i] = 4; break; }    /* Boden an gleicher Stelle, wegen der Animationen */
            kind[k] |= 8;
        }
    /* Spiegelbild nur zur Haelfte ersetzt: dann bleibt die Figur aus dem Spiel */
    for (k = 0; k < a; k++) if (kind[k] == 9 && lumpinfo[k].name[6]) {
        int p = 0, q = 0; const char *m = lumpinfo[k].name;
        for (i = a; i < n; i++) if (kind[i] == 1 && !strncasecmp(m, lumpinfo[i].name, 4)) { p |= pair(m[4], m[5], lumpinfo[i].name); q |= pair(m[6], m[7], lumpinfo[i].name); }
        if (!p || !q) { kind[k] = 1; for (i = a; i < n; i++) if (kind[i] == 1 && clash(m, lumpinfo[i].name)) kind[i] = 4; }
    }
    for (k = 0; k < a; k++) {
        int w = is(&lumpinfo[k], "S_END") ? 1 : is(&lumpinfo[k], "F_END") ? 2 : 0;
        if (w) for (i = a; i < n; i++) if (kind[i] == w) out[o++] = lumpinfo[i];
        if (kind[k] != 9) out[o++] = lumpinfo[k];
    }
    for (i = a; i < n; i++) if (!kind[i]) out[o++] = lumpinfo[i];
    for (i = 0; i < o; i++) out[i].next = NULL;
    free(kind); free(lumpinfo); lumpinfo = out; numlumps = o;
    __real_W_GenerateHashTable();
}
wad_file_t *__real_W_AddFile(char *name);
wad_file_t *__wrap_W_AddFile(char *name) { if (numlumps && !addon_first) addon_first = numlumps; return __real_W_AddFile(name); }

/* ---------------- Angaben aus der WAD: Episode 5, UMAPINFO ---------------- */
#include <stdio.h>
#include "doomstat.h"
int has_ep5(void) { static int k = -1; if (k < 0) k = gamemode == retail && W_CheckNumForName("E5M1") >= 0; return k; }
/* ganzer Text eines Eintrags, mit abschliessender Null */
const char *lump_text(char *name) {
    static char *t; int n = W_CheckNumForName(name), l; if (n < 0) return "";
    l = W_LumpLength(n); free(t); t = malloc(l + 1); if (!t) return "";
    W_ReadLump(n, t); t[l] = 0;
    char *d = t; for (char *s = t; *s; s++) if (*s != '\r') *d++ = *s; *d = 0; return t;
}
static const char *tp, *te;                                 /* Lesestelle */
static int token(char *o, int max) {                        /* 0 Ende, 1 Wort oder Zeichen, 2 Zeichenkette */
    int n = 0;
    for (;;) {
        while (tp < te && (unsigned char)*tp <= ' ') tp++;
        if (tp + 1 < te && tp[0] == '/' && tp[1] == '/') { while (tp < te && *tp != '\n') tp++; }
        else if (tp + 1 < te && tp[0] == '/' && tp[1] == '*') { tp += 2; while (tp + 1 < te && !(tp[0] == '*' && tp[1] == '/')) tp++; tp += 2; }
        else break;
    }
    o[0] = 0; if (tp >= te) return 0;
    if (*tp == '"') {
        for (tp++; tp < te && *tp != '"'; tp++) { if (*tp == '\\' && tp + 1 < te) tp++; if (n < max - 1) o[n++] = *tp; }
        tp++; o[n] = 0; return 2;
    }
    while (tp < te && (isalnum((unsigned char)*tp) || *tp == '_' || *tp == '-')) { if (n < max - 1) o[n++] = *tp; tp++; }
    if (!n) o[n++] = *tp++;
    o[n] = 0; return 1;
}
/* Eintrag "key" des laufenden Levels aus UMAPINFO, NULL wenn es ihn nicht gibt */
const char *umap_cur(const char *key) {
    static char val[64]; char w[64], map[9]; int n = W_CheckNumForName("UMAPINFO"), k, depth = 0, here = 0;
    if (n < 0) return NULL;
    if (gamemode == commercial) sprintf(map, "MAP%02d", gamemap); else sprintf(map, "E%dM%d", gameepisode, gamemap);
    tp = W_CacheLumpNum(n, PU_STATIC); te = tp + W_LumpLength(n);
    while ((k = token(w, sizeof w))) {
        if (k == 1 && w[0] == '{') depth++;
        else if (k == 1 && w[0] == '}') { depth--; here = 0; }
        else if (!depth && k == 1 && !strcasecmp(w, "map")) { token(w, sizeof w); here = !strcasecmp(w, map); }
        else if (depth == 1 && here && k == 1 && !strcasecmp(w, key)) {
            token(w, sizeof w); if (w[0] != '=') continue;
            if (token(val, sizeof val) == 2 && val[0]) return val;
        }
    }
    return NULL;
}
/* dasselbe, aber nur wenn es den genannten Eintrag in der WAD gibt */
const char *umap_lump(const char *key) { const char *v = umap_cur(key); return v && strlen(v) > 2 && strlen(v) < 9 && W_CheckNumForName((char *)v) >= 0 ? v : NULL; }
