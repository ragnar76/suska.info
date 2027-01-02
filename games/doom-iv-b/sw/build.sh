#!/bin/bash
# Uebersetzt Doom (../doomgeneric) mit der Anpassung in suska.c zu DOOM.BIN.
set -e; cd "$(dirname "$0")"; P=riscv64-unknown-elf; D=../doomgeneric; B=${1:-/tmp/doom-build}; mkdir -p $B/src
# Kopie des Quellcodes mit hoeheren Grenzen (fuer aufwendige Zusatz-WADs) und zugeschnittenen Breitbildern
cp $D/*.[ch] $B/src/; D=$B/src
patch -s -p1 -d $D < episode5.patch
lim() { grep -q "^#define $2[[:space:]]" $D/$1 || { echo "$2 fehlt"; exit 1; }; sed -i "s/^#define $2[[:space:]].*/#define $2 $3/" $D/$1; }
lim r_plane.c MAXVISPLANES 384; lim r_plane.c MAXOPENINGS "SCREENWIDTH*256"; lim r_defs.h MAXDRAWSEGS 1024; lim r_things.h MAXVISSPRITES 512
lim p_spec.h MAXPLATS 128; lim p_spec.h MAXCEILINGS 128; lim p_spec.h MAXBUTTONS 64; lim p_spec.c MAXLINEANIMS 1024
sed -i '/^void V_DrawPatch(/,/^}/{s/^    if (x < 0$/    if (0/;/^     || x + SHORT(patch->width) > SCREENWIDTH$/d;s/^\( *\)for ( ; col<w ;/\1if (w > SCREENWIDTH \&\& x == 0) { x -= (w - SCREENWIDTH) \/ 2; desttop -= (w - SCREENWIDTH) \/ 2; }\n&/;s/^\( *\)column = (column_t \*)((byte \*)patch/\1if (x < 0) continue; if (x >= SCREENWIDTH) break;\n&/}' $D/v_video.c
[ $(grep -c "x >= SCREENWIDTH) break" $D/v_video.c) = 1 ] && [ $(grep -c "x == 0) { x -=" $D/v_video.c) = 1 ]
# W, A, S, D zusaetzlich zu den Cursortasten, Q und E wechseln die Waffe
sed -i "s/gamekeydown\[key_up\]/(gamekeydown[key_up] || gamekeydown['w'])/;s/gamekeydown\[key_down\]/(gamekeydown[key_down] || gamekeydown['s'])/;s/gamekeydown\[key_strafeleft\]/(gamekeydown[key_strafeleft] || gamekeydown['a'])/;s/gamekeydown\[key_straferight\]/(gamekeydown[key_straferight] || gamekeydown['d'])/;s/ev->data1 == key_prevweapon)/(ev->data1 == key_prevweapon || ev->data1 == 'q'))/;s/ev->data1 == key_nextweapon)/(ev->data1 == key_nextweapon || ev->data1 == 'e'))/" $D/g_game.c
[ $(grep -c "|| gamekeydown\['[wasd]'\]\||| ev->data1 == '[qe]'" $D/g_game.c) = 6 ]
L="dummy am_map doomdef doomstat dstrings d_event d_items d_iwad d_loop d_main d_mode d_net f_finale f_wipe
   g_game hu_lib hu_stuff info i_cdmus i_endoom i_joystick i_scale i_sound i_system i_timer memio m_argv m_bbox
   m_cheat m_config m_controls m_fixed m_menu m_misc m_random p_ceilng p_doors p_enemy p_floor p_inter p_lights
   p_map p_maputl p_mobj p_plats p_pspr p_saveg p_setup p_sight p_spec p_switch p_telept p_tick p_user r_bsp
   r_data r_draw r_main r_plane r_segs r_sky r_things sha1 sounds statdump st_lib st_stuff s_sound tables v_video
   wi_stuff w_checksum w_file w_main w_wad z_zone i_input doomgeneric"
F="--specs=picolibc.specs -march=rv32im -mabi=ilp32 -mcmodel=medany -O2 -std=gnu11 -fno-inline-functions-called-once -fno-tree-loop-distribute-patterns -ffunction-sections -fdata-sections -fno-strict-aliasing -fcommon -DCMAP256 -DDOOMGENERIC_RESX=320 -DDOOMGENERIC_RESY=200 -DNORMALUNIX -DLINUX -D_DEFAULT_SOURCE -I$D -I. -w"
export P D B F
printf '%s\n' $L | xargs -P 8 -I{} sh -c '$P-gcc $F $([ {} = m_fixed ] || echo -include inl.h) -c $D/{}.c -o $B/{}.o || echo "FEHLER {}"'
$P-gcc $F -DFEATURE_SOUND -Istub -c $D/i_sound.c -o $B/i_sound.o
$P-gcc $F -DFEATURE_SOUND -Istub -c $D/m_config.c -o $B/m_config.o
for w in r_draw:R_DrawColumn r_draw:R_DrawSpan r_draw:R_DrawColumnLow r_draw:R_DrawSpanLow r_data:R_GetColumn r_segs:R_RenderSegLoop r_plane:R_DrawPlanes r_things:R_DrawMaskedColumn m_fixed:FixedDiv; do $P-objcopy --weaken-symbol=${w#*:} $B/${w%:*}.o; done
for f in suska sound fast mem sd fat addon; do $P-gcc $F -c $f.c -o $B/$f.o; done; $P-gcc $F -c start.S -o $B/start.o
$P-gcc $F -nostartfiles -Wl,--wrap=wipe_ScreenWipe,--wrap=R_RenderPlayerView,--wrap=HU_Ticker,--wrap=W_GenerateHashTable,--wrap=W_AddFile,--gc-sections,--no-warn-rwx-segments,-Map=$B/doom.map -T link.ld -o $B/doom.elf $B/start.o $(printf "$B/%s.o " $L suska sound fast mem sd fat addon) -lm
$P-objcopy -O binary $B/doom.elf ../DOOM.BIN; $P-size $B/doom.elf; ls -la ../DOOM.BIN
