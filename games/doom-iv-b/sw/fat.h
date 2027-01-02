/* Kleine FAT16/FAT32-Ablage fuer Spielstaende im Hauptverzeichnis. GPL 2. */
#pragma once
#include <stdint.h>
/* Sektoren lesen und schreiben, 1 = gelungen (sw/sd.c, im Test sim/fat_test.c) */
int sd_read(uint32_t lba, void *d, uint32_t n);
int sd_write(uint32_t lba, const void *d, uint32_t n);
/* Karte einschalten und erkennen; Schreibschutz-Schieber */
const char *sd_init(void);
int sd_protected(void);
/* Ergebnis 0 = gut, sonst kurze Fehlermeldung. Namen: 11 Zeichen wie im Verzeichnis */
const char *fat_mount(void);
/* Datei lesen; *len = Laenge, 0 wenn es sie nicht gibt. d auf ganze Sektoren aufgerundet */
const char *fat_load(const char *name, uint8_t *d, uint32_t max, uint32_t *len);
/* Datei anlegen oder ersetzen: erst neue Cluster schreiben, dann Verzeichnis, dann
   alte freigeben. d muss bis zum Sektorende lesbar sein */
const char *fat_save(const char *name, const uint8_t *d, uint32_t len);
