#!/bin/bash
# Uebersetzt Doom (../doomgeneric) mit der Anpassung in suska.c zu DOOM.BIN.
set -e; cd "$(dirname "$0")"; P=riscv64-unknown-elf; D=../doomgeneric; B=${1:-/tmp/doom-build}; mkdir -p $B
L="dummy am_map doomdef doomstat dstrings d_event d_items d_iwad d_loop d_main d_mode d_net f_finale f_wipe
   g_game hu_lib hu_stuff info i_cdmus i_endoom i_joystick i_scale i_sound i_system i_timer memio m_argv m_bbox
   m_cheat m_config m_controls m_fixed m_menu m_misc m_random p_ceilng p_doors p_enemy p_floor p_inter p_lights
   p_map p_maputl p_mobj p_plats p_pspr p_saveg p_setup p_sight p_spec p_switch p_telept p_tick p_user r_bsp
   r_data r_draw r_main r_plane r_segs r_sky r_things sha1 sounds statdump st_lib st_stuff s_sound tables v_video
   wi_stuff w_checksum w_file w_main w_wad z_zone i_input doomgeneric"
F="--specs=picolibc.specs -march=rv32im -mabi=ilp32 -mcmodel=medany -O2 -std=gnu11 -fno-tree-loop-distribute-patterns -ffunction-sections -fdata-sections -fno-strict-aliasing -fcommon -DCMAP256 -DDOOMGENERIC_RESX=320 -DDOOMGENERIC_RESY=200 -DNORMALUNIX -DLINUX -D_DEFAULT_SOURCE -I$D -I. -w"
export P D B F
printf '%s\n' $L | xargs -P 8 -I{} sh -c '$P-gcc $F -c $D/{}.c -o $B/{}.o || echo "FEHLER {}"'
$P-gcc $F -DFEATURE_SOUND -Istub -c $D/i_sound.c -o $B/i_sound.o
$P-gcc $F -DFEATURE_SOUND -Istub -c $D/m_config.c -o $B/m_config.o
for w in r_draw:R_DrawColumn r_draw:R_DrawSpan m_fixed:FixedDiv; do $P-objcopy --weaken-symbol=${w#*:} $B/${w%:*}.o; done
for f in suska sound fast mem; do $P-gcc $F -c $f.c -o $B/$f.o; done; $P-gcc $F -c start.S -o $B/start.o
$P-gcc $F -nostartfiles -Wl,--wrap=wipe_ScreenWipe,--gc-sections,--no-warn-rwx-segments,-Map=$B/doom.map -T link.ld -o $B/doom.elf $B/start.o $(printf "$B/%s.o " $L suska sound fast mem) -lm
$P-objcopy -O binary $B/doom.elf ../DOOM.BIN; $P-size $B/doom.elf; ls -la ../DOOM.BIN
