/* Test von sw/fat.c auf dem PC: fat_test abbild befehl ...
   save NAME11 datei | load NAME11 datei | stop n: nach n Sektoren faellt der Strom aus */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../sw/fat.h"
static FILE *f; static long writes, stop = -1;
int sd_read(uint32_t l, void *d, uint32_t n) { return !fseek(f, (long)l * 512, 0) && fread(d, 512, n, f) == n; }
int sd_write(uint32_t l, const void *d, uint32_t n) {
    for (; n; n--, l++, d = (const char *)d + 512) {
        if (stop >= 0 && writes >= stop) { fclose(f); printf("STROM WEG\n"); exit(0); }
        writes++; fseek(f, (long)l * 512, 0); if (fwrite(d, 512, 1, f) != 1) return 0;
    }
    return 1;
}
int main(int c, char **v) {
    static uint8_t b[1 << 21]; const char *e; uint32_t n; f = fopen(v[1], "r+b");
    if ((e = fat_mount())) { printf("mount: %s\n", e); return 1; }
    for (int i = 2; i < c; i++) {
        if (!strcmp(v[i], "stop")) { stop = atol(v[++i]); continue; }
        FILE *q; int s = !strcmp(v[i], "save"); char *nm = v[++i], *fn = v[++i];
        if (s) { memset(b, 0, sizeof b); q = fopen(fn, "rb"); n = fread(b, 1, sizeof b, q); fclose(q); e = fat_save(nm, b, n); }
        else { e = fat_load(nm, b, sizeof b, &n); q = fopen(fn, "wb"); if (!e) fwrite(b, 1, n, q); fclose(q); }
        if (e) { printf("%s\n", e); fclose(f); return 1; }
    }
    fclose(f); printf("ok %ld\n", writes); return 0;
}
