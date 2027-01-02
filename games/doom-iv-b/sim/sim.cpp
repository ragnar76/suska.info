// Doom-Core in Verilator. Aufrufe:
//   Vsoc ram  DOOM.BIN spiel.wad "Parameter" Bilder   Dateien liegen schon im RAM
//   Vsoc card karte.img [crc]                         laden ueber das SD-Karten-Modell
// Bilder kommen direkt aus dem Bildspeicher (bildNNN.ppm), dazu ein Bild vom
// Videoausgang (video.ppm).
#include "Vsoc.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
static unsigned last_pc;
extern "C" void pc_probe(int pc) { last_pc = pc; }
typedef uint8_t u8; typedef uint32_t u32;
static std::vector<u32> m(1 << 24);
static long load(const char *n, u32 a) { FILE *f = fopen(n, "rb"); if (!f) { perror(n); exit(2); } long k = fread((u8 *)m.data() + a, 1, 1 << 26, f); fclose(f); return k; }
// SD-Karte im SPI-Modus (SDHC), liest aus einer Abbilddatei
struct Card {
    FILE *f = nullptr; int bad = 0; u8 in = 0, out = 0xFF; int bits = 0, clk = 0, n = 0; u8 c[6]; std::vector<u8> q; size_t qi = 0; bool multi = false; u32 lba = 0; int wr = 0, wi = 0; u32 wl = 0; u8 wb[514]; long wrote = 0; int acmd = 0, tries = 0; long sectors = 0;
    static uint16_t crc(const u8 *p, int n) { uint16_t c = 0; while (n--) { c ^= *p++ << 8; for (int i = 0; i < 8; i++) c = c & 0x8000 ? c << 1 ^ 0x1021 : c << 1; } return c; }
    void sector(u32 l) { u8 b[512] = {0}; fseek(f, (long)l * 512, 0); if (fread(b, 1, 512, f)) {} q.push_back(255); q.push_back(255); q.push_back(0xFE); uint16_t k = crc(b, 512); sectors++;
        if (bad && sectors % 50 == 0) b[100] ^= 4; for (u8 x : b) q.push_back(x); q.push_back(k >> 8); q.push_back(k); }
    void byte(u8 v) {
        if (wr == 1) { if (v == 0xFE) { wr = 2; wi = 0; } return; }
        if (wr == 2) { wb[wi++] = v; if (wi == 514) { wr = 0; q.clear(); qi = 0; q.push_back(0xE5); for (int i = 0; i < 40; i++) q.push_back(0); fseek(f, (long)wl * 512, 0); fwrite(wb, 1, 512, f); fflush(f); wrote++; } return; }
        if (n || (v & 0xC0) == 0x40) { c[n++] = v; if (n < 6) return; n = 0; int k = c[0] & 63; u32 a = c[1] << 24 | c[2] << 16 | c[3] << 8 | c[4];
            multi = false; q.clear(); qi = 0; q.push_back(255); if (k == 12) q.push_back(255);
            if (k == 0) q.push_back(1); else if (k == 8) { for (u8 x : {1, 0, 0, 1, 0xAA}) q.push_back(x); }
            else if (k == 55) q.push_back(1); else if (k == 41) q.push_back(++tries < 3 ? 1 : 0); else if (k == 58) { for (u8 x : {0, 0xC0, 0xFF, 0x80, 0}) q.push_back(x); }
            else if (k == 16) q.push_back(0); else if (k == 17) { q.push_back(0); sector(a); } else if (k == 18) { q.push_back(0); lba = a; multi = true; sector(lba++); }
            else if (k == 24) { q.push_back(0); wl = a; wr = 1; } else if (k == 12) { q.push_back(0); q.push_back(0); } else q.push_back(4); }
    }
    int step(int cs, int sck, int mosi) {
        if (cs) { bits = 0; n = 0; out = 255; clk = sck; return 1; }
        if (sck && !clk) { in = in << 1 | mosi; if (++bits == 8) { byte(in); } }
        if (!sck && clk) { out = out << 1 | 1; if (bits == 8) { bits = 0; if (qi >= q.size() && multi) { q.clear(); qi = 0; sector(lba++); } out = qi < q.size() ? q[qi++] : 255; } }
        clk = sck; return out >> 7;
    }
};
int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv); setvbuf(stdout, 0, _IOLBF, 4096);
    Vsoc *t = new Vsoc; bool ram = !strcmp(argv[1], "ram"); Card card; long maxpic = 5;
    if (ram) { load(argv[2], 0); long k = load(argv[3], 0x2000000); m[0x3EFFFFC / 4] = k; strcpy((char *)m.data() + 0x3EFFE00, argv[4]); maxpic = atol(argv[5]); }
    else { card.f = fopen(argv[2], "rb"); card.bad = argc > 3; }
    if (ram) { u32 k = 0; if (const char *e = getenv("PWAD")) { k = load(e, 0x1200000); m[0x3EFFFE4 / 4] = 0x41200000; m[0x3EFFFE8 / 4] = k; } m[0x3EFFFE0 / 4] = k ? 0x31444441 : 0; }   // Zusatz-WAD
    bool slot = !ram; if (ram && getenv("CARD")) { card.f = fopen(getenv("CARD"), "r+b"); slot = true; }   // WP=1: schreibgeschuetzt
    // KEYS="bild:hex,bild:hex": Bytes vom AVR nach dem genannten Bild
    std::vector<std::pair<long, int>> keys; size_t ki = 0; long kt = 0; int kb = 0, kbit = -1;
    if (const char *e = getenv("KEYS")) { char *p = (char *)e; while (*p) { long a = strtol(p, &p, 10); p++; int b = strtol(p, &p, 16); keys.push_back({a, b}); if (*p) p++; } }
    long every = argc > 6 ? atol(argv[6]) : 1;
    std::vector<u32> fb(32768), pal(256);
    u32 row[4] = {0}, p1 = 0, p2 = 0; bool open[4] = {0}, v1 = 0, v2 = 0; long n, err = 0, pics = 0, frames = 0; int done = -1, page = 0; std::vector<u32> ft;
    t->sim_mode = ram ? 3 : 1; t->rst_i = 1; t->prst = 1; t->KEYB_RxD = 1; t->SD_MISO = 1; double pt = 0; FILE *f = nullptr; long px = 0; int vs = 1, pv = 0; bool want = false;
    FILE *wav = fopen("ton.raw", "wb");                       // 16 Bit stereo, 49769 Hz
    // PROF=n: ab n Millionen Takten Stichproben des Programmzaehlers nach prof.txt
    bool prof = getenv("PROF"); long pfrom = prof ? atol(getenv("PROF")) : 0; std::vector<u32> hist(1 << 20);
    int ub = -1, uc = 0, uv = 0; FILE *uf = fopen("uart.txt", "wb");   // serieller Ausgang, 2240 Takte je Bit
    long tb = 0; const int getenv_wp = getenv("WP") ? 1 : 0;
    long limit = getenv("LIMIT") ? atol(getenv("LIMIT")) : 0;   // Fehlersuche: nach so vielen Takten aufhoeren
    for (n = 0; n < (limit ? limit : 4000000000L); n++) {
        if (n == 20) { t->rst_i = 0; t->prst = 0; }
        t->RAM_DI = v2 ? p2 : 0xDEADBEEF; t->clk = 0; t->eval();
        int c = t->RAM_RASn << 2 | t->RAM_CASn << 1 | t->RAM_WEn, b = t->RAM_BA; u32 a = t->RAM_ADR;
        v2 = v1; p2 = p1; v1 = false;
        if (c == 3) { if (open[b]) err++; open[b] = true; row[b] = a; }
        else if (c == 5 || c == 4) {
            if (!open[b]) err++;
            u32 &w = m[row[b] << 11 | b << 9 | (a & 511)];
            if (c == 5) { p1 = w; v1 = true; if (limit && n > limit - 3000 && !(a & 7)) printf("R %08x\n", 0x40000000 + ((row[b] << 11 | b << 9 | (a & 511)) << 2)); }
            else { u32 k = 0; for (int i = 0; i < 4; i++) if (!(t->RAM_DQMn >> i & 1)) k |= 255u << 8 * i; w = (w & ~k) | (t->RAM_DO & k); }
        } else if (c == 2) { if (a & 1024) open[0] = open[1] = open[2] = open[3] = false; else open[b] = false; }
        t->clk = 1; t->eval();
        if (ub < 0) { if (!t->UART_TxD) { ub = 0; uc = 1120; uv = 0; } }
        else if (--uc == 0) { uc = 2240; if (ub && ub < 9) uv |= t->UART_TxD << (ub - 1); if (ub == 9) { fputc(t->UART_TxD ? uv : '#', uf); fflush(uf); ub = -1; } else ub++; }
        t->SD_CDn = !slot; t->SD_WP = getenv_wp; if (slot) { if (!t->SD_PWRn) t->SD_MISO = card.step(t->SD_CSn, t->SD_CLK, t->SD_MOSI); }
        if (kbit < 0) { if (ki < keys.size() && (keys[ki].first < 0 ? n >= -keys[ki].first * 1000000 : frames >= keys[ki].first)) { kb = keys[ki++].second << 1 | 0x600; kbit = 0; kt = 0; } }
        else { t->KEYB_RxD = kb >> kbit & 1; if (++kt == 11008) { kt = 0; if (++kbit == 11) kbit = -1; } }
        // Neustart (LEDs gehen auf 0): das Ladeprogramm wuerde DOOM.BIN neu laden, hier macht es die Simulation
        { static int ol = 0; if (ram && ol && !t->led) { load(argv[2], 0); printf("\nNEUSTART bei Takt %ld\n", n); } ol = t->led; }
        if (t->sim_we) {
            u32 d = t->sim_dat;
            if (d >> 31) { done = d & 1; break; }
            else if (d >> 30) { if (tb) ft.push_back(n - tb); else ft.push_back(d & 0x3FFFFFFF); }
            else if (d >> 28 == 3) tb = n;                 // Pruefsumme nicht mitmessen
            else if (d >> 29) { frames++; if (frames % every == 0) want = true; }
            else putchar(d);
        }
        if (wav && t->snd_stb) { int16_t w[2] = {(int16_t)t->snd_l, (int16_t)t->snd_r}; fwrite(w, 2, 2, wav); }
        if (prof && n % 61 == 0 && frames > 0 && n >= pfrom * 1000000) hist[last_pc >> 2 & 0xFFFFF]++;   // letzter fertiger Befehl
        pt += 25.171 / 86.0 * 2;
        if (pt >= 1) {
            pt -= 1; pv ^= 1; t->pclk = pv; t->eval();
            if (pv) {
                if (!f && want && vs == 0 && t->V_VSYNC) { char s[40]; snprintf(s, 40, "bild%03ld.ppm", pics); f = fopen(s, "w"); fprintf(f, "P6 640 480 255\n"); px = 0; want = false; }
                vs = t->V_VSYNC;
                if (f && t->V_B >> 9) { fputc(t->V_R, f); fputc(t->V_G, f); fputc(t->V_B & 255, f); if (++px == 640 * 480) { fclose(f); f = nullptr; if (++pics == maxpic) break; } }
            }
        }
    }
    printf("\nTakte %ld (%.2f s), Bilder %ld, Protokollfehler %ld, Sektoren %ld/%ld, Ende %d\n", n, n / 86e6, frames, err, card.sectors, card.wrote, done);
    if (ft.size() > 2) { double s = 0; for (size_t i = 1; i < ft.size(); i++) s += ft[i]; printf("Mittel %.1f Bilder/s ueber %zu Bilder\n", 86e6 * (ft.size() - 1) / s, ft.size() - 1); }
    if (ft.size() > 12) { printf("Letzte:"); for (size_t i = ft.size() - 6; i < ft.size(); i++) printf(" %.1f", ft[i] / 86000.0); printf(" ms\n"); }
    if (prof) { FILE *q = fopen("prof.txt", "w"); for (u32 i = 0; i < hist.size(); i++) if (hist[i]) fprintf(q, "%08x %u\n", 0x40000000 + i * 4, hist[i]); fclose(q); }
    return done == 1 || err;
}
