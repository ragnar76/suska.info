------------------------------------------------------------------------
-- Grenzflug - waagerecht scrollendes Ballerspiel fuer die Suska-IV-B
-- (IV-BH, HDMI)
--
-- Eigenstaendiger Core ohne Suska-IP, Bild 640x480 @ 60 Hz.
-- Ueber einer Gebirgslandschaft (2048 Pixel breit, laeuft um) gehen
-- sechs Siedler spazieren. Greifer sinken herab, packen einen Siedler und
-- tragen ihn nach oben. Kommen sie oben an, ist der Siedler verloren und
-- aus dem Greifer wird ein schneller Jaeger, der das Schiff verfolgt.
-- Wer einen tragenden Greifer abschiesst, laesst den Siedler fallen: Das
-- Schiff kann ihn auffangen und absetzen, ein kurzer Fall geht gut, ein
-- langer nicht. Sind alle Siedler verloren, werden alle Greifer zu Jaegern.
--
-- Oben die Anzeige: Punkte, in der Mitte der Scanner (die ganze Welt,
-- mit dem Schiff in der Mitte), rechts Leben, Bomben und Welle.
--
-- Steuerung (ueber den AVR, IKBD-Protokoll), alles gleichzeitig nutzbar:
--   Tastatur        : Cursortasten oder W/A/S/D, Leertaste feuert,
--                     B oder Return zuendet eine Bombe
--   Joystick 0 / 1  : hoch/runter, links/rechts gibt Schub und wendet,
--                     Feuer
--   Driving Control.: Drehen bewegt das Schiff hoch/runter
-- Eine Bombe zerstoert alle Gegner im Bild, drei pro Leben.
--
-- Ablauf: Nach dem Einschalten Titelbild mit "PRESS BUTTON TO PLAY",
-- Feuer startet ein Spiel. Kommt IDLE_SEC Sekunden lang keine Eingabe
-- (im Spiel viermal so lange), fliegt der Computer vor. Feuer startet
-- dann ein Spiel, jede andere Eingabe fuehrt zum Titelbild.
-- Nach "GAME OVER" ist Feuer 3 s gesperrt.
--
-- Schalter (CONFIG, '1' = oben): CONFIG(10): Ton an/aus.
-- LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller
--       erkannt, LED4 PLL nicht eingerastet.
--
-- Darstellung ohne Bildspeicher: Die Spiel-Engine rechnet nach jedem Bild
-- die Bildschirmposition aller Objekte aus. Waehrend jeder Zeile stellt
-- P_PREP fuer die naechste Zeile die betroffenen Grafikzeilen bereit,
-- beim Bildaufbau werden nur noch x-Positionen verglichen.
------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.gf_pkg.all;

entity GRENZFLUG_IV_B is
    generic(
        HDMI_FORMAT      : boolean := true; -- IV-BH; false = IV-BV (VGA-DAC)
        INIT_WAIT_FRAMES : integer range 1 to 63 := 30;
        IDLE_SEC         : integer range 1 to 60 := 15; -- ohne Eingabe so lange bis zur Vorfuehrung
        SD_PWR_WAIT      : integer := 6300000; -- Karte aus- und einschalten, je 0,25 s
        SIM_FAST_TICK    : boolean := false  -- nur Simulation: Spieltakt pro Zeile statt pro Bild
    );
    port(
        CLK_IN6     : in  std_logic; -- 16 MHz
        RESET_COREn : in  std_logic;
        RESETn      : in  std_logic;
        CONFIG      : in  std_logic_vector(1 to 10);

        V_R         : out std_logic_vector(9 downto 0);
        V_G         : out std_logic_vector(9 downto 0);
        V_B         : out std_logic_vector(9 downto 0);
        V_HSYNC     : out std_logic;
        V_VSYNC     : out std_logic;
        VDAC_CLK    : out std_logic;

        KEYB_RxD    : in  std_logic;
        KEYB_TxD    : out std_logic;

        DAC_SCLK    : out std_logic;
        DAC_SDATA   : out std_logic;
        DAC_SYNCn   : out std_logic;
        DAC_LDACn   : out std_logic;

        -- SD-Karte (grosser Steckplatz) fuer die Bestenliste
        SDC1_CDn    : in  std_logic := '1';
        SDC1_WP     : in  std_logic := '1';
        SDC1_MISO   : in  std_logic := '1';
        SDC1_PWRn   : out std_logic;
        SDC1_CSn    : out std_logic;
        SDC1_CLK    : out std_logic;
        SDC1_MOSI   : out std_logic;

        LED1        : out std_logic;
        LED2        : out std_logic;
        LED3        : out std_logic;
        LED4        : out std_logic
    );
end entity GRENZFLUG_IV_B;

architecture rtl of GRENZFLUG_IV_B is

    component PLL_25M is
        port(areset : in std_logic; inclk0 : in std_logic; c0 : out std_logic; locked : out std_logic);
    end component;

    -- 640x480@60
    constant H_VIS   : integer := 640;
    constant H_FP    : integer := 16;
    constant H_SYNC  : integer := 96;
    constant H_TOTAL : integer := 800;
    constant V_VIS   : integer := 480;
    constant V_FP    : integer := 10;
    constant V_SYNC  : integer := 2;
    constant V_TOTAL : integer := 525;

    -- Spielfeld
    constant PF_TOP   : integer := 48;   -- unter der Anzeige
    constant GROUND_Y : integer := 470;  -- Boden, hier stehen die Siedler
    constant COL_Y    : integer := GROUND_Y - 18; -- Oberkante eines stehenden Siedlers
    constant SHIP_W   : integer := 48;  -- Grafiken werden doppelt gross gezeichnet
    constant SHIP_H   : integer := 20;
    constant SHIP_YMIN: integer := PF_TOP + 4;
    constant SHIP_YMAX: integer := GROUND_Y - SHIP_H - 2;
    constant EN_W     : integer := 24;
    constant EN_H     : integer := 20;
    constant NE       : integer := 8;    -- Gegner gleichzeitig
    constant NC       : integer := 6;    -- Siedler
    constant NB       : integer := 3;    -- Strahlen
    constant NU       : integer := 4;    -- feindliche Kugeln
    constant NX       : integer := 4;    -- Explosionen
    constant VX_MAX   : integer := 176;  -- Schiff, 1/16 Pixel pro Bild
    constant BEAM_LEN : integer := 48;
    constant SAFE_FALL: integer := 330;  -- wer tiefer als hier losgelassen wird, landet sicher
    constant SCAN_X   : integer := 192;  -- Scanner: x 192..447
    constant SCAN_Y   : integer := 5;    -- Scanner: y 5..41

    signal clk       : std_logic;
    signal locked    : std_logic;
    signal rstc_s, rsts_s : std_logic_vector(1 downto 0) := "00";
    signal rst       : std_logic;
    signal cfg_s1, cfg_s2 : std_logic_vector(1 to 10);

    signal hcnt      : integer range 0 to H_TOTAL - 1 := 0;
    signal vcnt      : integer range 0 to V_TOTAL - 1 := 0;
    -- nur Simulation: '1' haelt SIM_FAST_TICK an, damit die Testbench ein
    -- ganzes Bild mit festem Spielstand aufzeichnen kann (Screenshots)
    signal sim_hold  : std_logic := '0';
    signal frame_tick: std_logic := '0';
    signal fcnt      : unsigned(5 downto 0) := (others => '0');

    -- Eingaben
    signal keys      : std_logic_vector(0 to 127);
    signal joy0, joy1 : std_logic_vector(7 downto 0);
    signal rx_strobe : std_logic;
    signal j_up, j_down, j_left, j_right, j_fire : std_logic;
    signal drv_delta : integer range -32 to 32;
    signal drv_det   : std_logic_vector(0 to 1);
    signal fire_old, bomb_old : std_logic := '0';

    -- Schiff
    signal ship_xf   : unsigned(14 downto 0) := to_unsigned(1024 * 16, 15); -- 4 Nachkommabits
    signal ship_y    : integer range 0 to 511 := 240;
    signal ship_vx   : integer range -VX_MAX to VX_MAX := 0;
    signal ship_dir  : std_logic := '1';  -- '1' = nach rechts
    signal ship_scr  : integer range 0 to 640 := 140; -- Bildschirm-x des Schiffs
    signal cam_x     : wx_t := (others => '0');
    signal dead_tmr  : integer range 0 to 255 := 0; -- >60 Explosion, 1..60 GET READY
    signal inv_tmr   : integer range 0 to 255 := 0; -- unverwundbar nach dem Neustart
    signal lives     : integer range 0 to 9 := 3;
    signal bombs     : integer range 0 to 9 := 3;
    signal shot_req, bomb_req, bomb_now : std_logic := '0';
    signal flash     : integer range 0 to 7 := 0;

    -- Strahlen
    signal b_on      : std_logic_vector(0 to NB - 1) := (others => '0');
    signal b_x       : wx_arr_t(0 to NB - 1) := (others => (others => '0')); -- linkes Ende
    signal b_dir     : std_logic_vector(0 to NB - 1) := (others => '1');
    type by_t is array (0 to NB - 1) of integer range 0 to 511;
    signal b_y       : by_t := (others => 0);
    type bt_t is array (0 to NB - 1) of integer range 0 to 31;
    signal b_tmr     : bt_t := (others => 0);

    -- Gegner: Greifer (kind '0') und Jaeger (kind '1')
    constant ST_SEEK : integer := 0;
    constant ST_DOWN : integer := 1;
    constant ST_LIFT : integer := 2;
    signal e_on      : std_logic_vector(0 to NE - 1) := (others => '0');
    signal e_kind    : std_logic_vector(0 to NE - 1) := (others => '0');
    signal e_x       : wx_arr_t(0 to NE - 1) := (others => (others => '0'));
    type ey_t   is array (0 to NE - 1) of integer range 0 to 511;
    type est_t  is array (0 to NE - 1) of integer range 0 to 3;
    type etg_t  is array (0 to NE - 1) of integer range 0 to 7;   -- 7 = kein Ziel
    type ev_t   is array (0 to NE - 1) of integer range -8 to 8;
    signal e_y, e_hov : ey_t := (others => 0);
    signal e_st      : est_t := (others => 0);
    signal e_tgt     : etg_t := (others => 7);
    signal e_vx      : ev_t := (others => 0);

    -- Siedler
    constant CS_WALK : integer := 0;
    constant CS_CARRY: integer := 1; -- von einem Greifer getragen
    constant CS_FALL : integer := 2;
    constant CS_SHIP : integer := 3; -- vom Schiff getragen
    signal c_alive   : std_logic_vector(0 to NC - 1) := (others => '1');
    signal c_tg      : std_logic_vector(0 to NC - 1) := (others => '0'); -- als Ziel vergeben
    signal c_dir     : std_logic_vector(0 to NC - 1) := (others => '0');
    signal c_x       : wx_arr_t(0 to NC - 1) := (others => (others => '0'));
    type cy_t  is array (0 to NC - 1) of integer range 0 to 511;
    type cst_t is array (0 to NC - 1) of integer range 0 to 3;
    type cv_t  is array (0 to NC - 1) of integer range 0 to 15;
    signal c_y, c_fy0 : cy_t := (others => COL_Y);
    signal c_st      : cst_t := (others => 0);
    signal c_vy      : cv_t := (others => 0);

    -- feindliche Kugeln, Position in 1/4 Pixel
    signal u_on      : std_logic_vector(0 to NU - 1) := (others => '0');
    type uxf_t is array (0 to NU - 1) of unsigned(12 downto 0);
    type uyf_t is array (0 to NU - 1) of integer range 0 to 2047;
    type uv_t  is array (0 to NU - 1) of integer range -12 to 12;
    type ut_t  is array (0 to NU - 1) of integer range 0 to 255;
    signal u_xf      : uxf_t := (others => (others => '0'));
    signal u_yf      : uyf_t := (others => 0);
    signal u_vx, u_vy : uv_t := (others => 0);
    signal u_tmr     : ut_t := (others => 0);

    -- Explosionen
    signal x_on      : std_logic_vector(0 to NX - 1) := (others => '0');
    signal x_x       : wx_arr_t(0 to NX - 1) := (others => (others => '0'));
    type xy_t is array (0 to NX - 1) of integer range 0 to 511;
    type xr_t is array (0 to NX - 1) of integer range 0 to 31;
    signal x_y       : xy_t := (others => 0);
    signal x_r       : xr_t := (others => 0);

    -- Welle, Punkte, Betriebsart
    signal wave      : integer range 1 to 99 := 1;
    signal w_total   : integer range 0 to 63 := 10;
    signal w_spawned : integer range 0 to 63 := 0;
    signal spawn_tmr : integer range 0 to 255 := 60;
    signal wave_pause: integer range 0 to 255 := 0;
    signal score     : integer range 0 to 999999 := 0;
    signal extra_at  : integer range 0 to 1048575 := 10000;
    type bcd6_t is array (0 to 5) of integer range 0 to 9;
    signal score_bcd : bcd6_t := (others => 0);
    signal over      : std_logic := '1';  -- kein Spiel aktiv (Titel oder Spielende)
    type mode_t is (M_TITLE, M_PLAY, M_DEMO, M_OVER);
    signal mode      : mode_t := M_TITLE;
    constant IDLE_FR : integer := IDLE_SEC * 60;
    signal idle_cnt  : integer range 0 to 4 * 60 * 60 := 0;
    signal over_tmr  : integer range 0 to 255 := 0;
    signal msg_big, msg_small : integer range 0 to 15 := 0;
    signal txt_pix, txt_box : std_logic;

    -- Bestenliste
    signal hs_check, hs_entry, hs_inv, hs_fire, hs_show : std_logic := '0';
    signal hs_left, hs_right : std_logic;
    signal hs_step   : integer range -3 to 3 := 0;
    signal hs_pix, hs_hl, hs_box : std_logic;
    signal hs_score  : std_logic_vector(23 downto 0);
    signal hs_inv_old : std_logic := '0'; -- im letzten Bild lief die Eingabe
    signal hs_col    : std_logic_vector(23 downto 0);

    -- Cheats und Danksagung
    signal sec_armed, sec_skip, sec_cred, hs_egg : std_logic;
    signal en_code, en_skip, en_cred : std_logic;
    signal armed_old, skip_req : std_logic := '0';
    signal cheated   : std_logic := '0';  -- Punkte zaehlen nicht fuer die Bestenliste
    signal cr_pix, cr_hl, cr_box : std_logic;
    signal s1_col    : std_logic_vector(23 downto 0) := (others => '1');
    constant LIVES_C : integer := 7;      -- mit Cheat
    signal over_tab  : std_logic := '0';  -- nach GAME OVER: Bestenliste zeigen
    signal lfsr      : std_logic_vector(15 downto 0) := x"BEEF";

    -- Vorfuehrung: Ziel aus dem letzten Bild
    signal au_have   : std_logic := '0';
    signal au_x      : wx_t := (others => '0');
    signal au_y      : integer range 0 to 511 := 0;
    signal au_bd     : integer range 0 to 2047 := 2047;
    signal au_bi     : integer range 0 to NE := NE;
    signal au_tmr    : integer range 0 to 15 := 0;
    signal au_off    : integer range -8 to 7 := 0;

    signal snd_start : std_logic := '0';
    signal snd_id    : integer range 0 to 15 := 0;
    signal hb        : std_logic := '0';
    signal act_cnt   : integer range 0 to 7 := 0;

    -- Spiel-Engine
    type eng_t is (E_IDLE, E_INPUT, E_CAM, E_BEAM, E_EN, E_COL, E_BUL, E_FIRE,
                   E_XPL, E_SPAWN, E_WAVE, E_SCR, E_BCD, E_DONE);
    signal eng       : eng_t := E_IDLE;
    signal idx       : integer range 0 to 15 := 0;
    signal sub       : integer range 0 to 3 := 0;
    signal bcd_sh    : unsigned(43 downto 0) := (others => '0');
    signal bcd_cnt   : integer range 0 to 20 := 0;

    -- Bildschirmpositionen (von der Engine nach jedem Bild berechnet)
    type sx_e_t is array (0 to NE - 1) of integer range -32 to 703;
    type sx_c_t is array (0 to NC - 1) of integer range -32 to 703;
    type sx_b_t is array (0 to NB - 1) of integer range -32 to 703;
    type sx_u_t is array (0 to NU - 1) of integer range -32 to 703;
    type sx_x_t is array (0 to NX - 1) of integer range -32 to 703;
    type mm_e_t is array (0 to NE - 1) of integer range 0 to 255;
    type mm_c_t is array (0 to NC - 1) of integer range 0 to 255;
    type my_e_t is array (0 to NE - 1) of integer range 0 to 63;
    type my_c_t is array (0 to NC - 1) of integer range 0 to 63;
    signal e_sx      : sx_e_t := (others => 0);
    signal e_vis     : std_logic_vector(0 to NE - 1) := (others => '0');
    signal c_sx      : sx_c_t := (others => 0);
    signal c_vis     : std_logic_vector(0 to NC - 1) := (others => '0');
    signal b_sx1, b_sx2 : sx_b_t := (others => 0);
    signal b_vis     : std_logic_vector(0 to NB - 1) := (others => '0');
    signal u_sx      : sx_u_t := (others => 0);
    signal u_vis     : std_logic_vector(0 to NU - 1) := (others => '0');
    signal x_sx      : sx_x_t := (others => 0);
    signal x_vis     : std_logic_vector(0 to NX - 1) := (others => '0');
    signal e_mx      : mm_e_t := (others => 0);
    signal e_my      : my_e_t := (others => 0);
    signal c_mx      : mm_c_t := (others => 0);
    signal c_my      : my_c_t := (others => 0);
    signal s_my      : integer range 0 to 63 := 0;
    signal win_mx    : integer range 0 to 255 := 0; -- linker Rand des Bildausschnitts im Scanner
    signal ship_show : std_logic := '0';

    -- Zeilenvorbereitung: nxt wird waehrend der Zeile berechnet, cur gilt beim Bildaufbau
    type lx_e_t  is array (0 to NE - 1) of integer range -32 to 703;
    type lb_e_t  is array (0 to NE - 1) of std_logic_vector(11 downto 0);
    type lx_c_t  is array (0 to NC - 1) of integer range -32 to 703;
    type lb_c_t  is array (0 to NC - 1) of std_logic_vector(4 downto 0);
    type lx_b_t  is array (0 to NB - 1) of integer range -32 to 703;
    type lx_u_t  is array (0 to NU - 1) of integer range -32 to 703;
    type lx_x_t  is array (0 to 2 * NX - 1) of integer range -64 to 767;
    type lm_e_t  is array (0 to NE - 1) of integer range 0 to 511;
    type lm_c_t  is array (0 to NC - 1) of integer range 0 to 511;
    signal n_e_on, c_e_on : std_logic_vector(0 to NE - 1) := (others => '0');
    signal n_e_kd, c_e_kd : std_logic_vector(0 to NE - 1) := (others => '0');
    signal n_e_x,  c_e_x  : lx_e_t := (others => 0);
    signal n_e_b,  c_e_b  : lb_e_t := (others => (others => '0'));
    signal n_c_on, c_c_on : std_logic_vector(0 to NC - 1) := (others => '0');
    signal n_c_x,  c_c_x  : lx_c_t := (others => 0);
    signal n_c_b,  c_c_b  : lb_c_t := (others => (others => '0'));
    signal n_b_on, c_b_on : std_logic_vector(0 to NB - 1) := (others => '0');
    signal n_b_x1, c_b_x1, n_b_x2, c_b_x2 : lx_b_t := (others => 0);
    signal n_u_on, c_u_on : std_logic_vector(0 to NU - 1) := (others => '0');
    signal n_u_x,  c_u_x  : lx_u_t := (others => 0);
    signal n_x_on, c_x_on : std_logic_vector(0 to 2 * NX - 1) := (others => '0');
    signal n_x_x,  c_x_x  : lx_x_t := (others => 0);
    signal n_me_on, c_me_on : std_logic_vector(0 to NE - 1) := (others => '0');
    signal n_me_x, c_me_x : lm_e_t := (others => 0);
    signal n_mc_on, c_mc_on : std_logic_vector(0 to NC - 1) := (others => '0');
    signal n_mc_x, c_mc_x : lm_c_t := (others => 0);
    signal n_s_on, c_s_on : std_logic := '0';
    signal n_s_b,  c_s_b  : std_logic_vector(23 downto 0) := (others => '0');
    signal n_s_x,  c_s_x  : integer range 0 to 640 := 0;
    signal n_ms_on, c_ms_on : std_logic := '0';
    signal p_i       : integer range 0 to 15 := 15;
    signal p_y       : integer range 0 to 1023 := 0;

    -- Gebirge, eine Zeile voraus berechnet (siehe P_TERR)
    signal t_a, t_b  : integer range 0 to 511 := 0;
    signal t_fr      : integer range 0 to 31 := 0;
    signal terr_top  : integer range 0 to 511 := 511;

    -- Bildaufbau, Stufe 1
    signal s1_sky_r, s1_sky_g, s1_sky_b : std_logic_vector(7 downto 0) := (others => '0');
    signal s1_star, s1_hud, s1_hudline, s1_scan_bg, s1_scan_fr, s1_win : boolean := false;
    signal s1_mount, s1_ridge, s1_gnd, s1_gline : boolean := false;
    signal s1_ehit   : std_logic_vector(0 to NE - 1) := (others => '0');
    type idx_e_t is array (0 to NE - 1) of integer range 0 to 15;
    signal s1_eidx   : idx_e_t := (others => 0);
    signal s1_chit   : std_logic_vector(0 to NC - 1) := (others => '0');
    type idx_c_t is array (0 to NC - 1) of integer range 0 to 7;
    signal s1_cidx   : idx_c_t := (others => 0);
    signal s1_shit   : boolean := false;
    signal s1_sidx   : integer range 0 to 31 := 0;
    signal s1_beam, s1_bul, s1_xpl : boolean := false;
    signal s1_xk     : integer range 0 to 3 := 0;
    signal s1_mme, s1_mmj, s1_mmc, s1_mms : boolean := false;
    signal s1_score, s1_life, s1_bomb, s1_wave, s1_txt, s1_tbox, s1_de : boolean := false;
    signal s1_hs, s1_vs : std_logic := '1';

    -- Sterne: je Band von vier Zeilen ein Stern an zufaelliger Stelle
    -- (in 1024 Pixeln Breite, ziehen mit einem Viertel des Tempos vorbei)
    type star_rom_t is array (0 to 127) of unsigned(6 downto 0);
    function mk_stars return star_rom_t is
        variable t : star_rom_t;
        variable v : integer := 12345;
    begin
        for i in 0 to 127 loop
            v := (v * 1103 + 4271) mod 65536;
            t(i) := to_unsigned(v / 512, 7);
        end loop;
        return t;
    end function;
    constant STARS : star_rom_t := mk_stars;

    -- Ziffern
    type seg_rom_t is array(0 to 9) of std_logic_vector(6 downto 0);
    constant SEGS : seg_rom_t := (
        "1111110", "0110000", "1101101", "1111001", "0110011",
        "1011011", "1011111", "1110000", "1111111", "1111011");

    function digit_on(d : integer range 0 to 9; qx, qy, w, h, t : integer) return boolean is
        variable s : std_logic_vector(6 downto 0);
        variable m0, m1 : integer;
    begin
        if qx < 0 or qx >= w or qy < 0 or qy >= h then
            return false;
        end if;
        s := SEGS(d);
        m0 := h / 2 - t / 2; m1 := m0 + t - 1;
        if s(6) = '1' and qy < t then return true; end if;
        if s(5) = '1' and qx >= w - t and qy <= m1 then return true; end if;
        if s(4) = '1' and qx >= w - t and qy >= m0 then return true; end if;
        if s(3) = '1' and qy >= h - t then return true; end if;
        if s(2) = '1' and qx < t and qy >= m0 then return true; end if;
        if s(1) = '1' and qx < t and qy <= m1 then return true; end if;
        if s(0) = '1' and qy >= m0 and qy <= m1 then return true; end if;
        return false;
    end function;

    function clamp(v, lo, hi : integer) return integer is
    begin
        if v < lo then return lo; elsif v > hi then return hi; else return v; end if;
    end function;

    function sgn(v : integer) return integer is
    begin
        if v > 0 then return 1; elsif v < 0 then return -1; else return 0; end if;
    end function;

    -- Weltkoordinate plus vorzeichenbehafteter Versatz
    function wadd(a : wx_t; d : integer) return wx_t is
    begin
        return a + unsigned(to_signed(d, 11));
    end function;

    -- Bildschirm-x aus Weltkoordinate, ausserhalb des Bildes -32
    function to_scr(a, cam : wx_t; w : integer) return integer is
        variable d : integer;
    begin
        d := to_integer(signed(a - cam));
        if d > -w and d < 640 then return d; else return -32; end if;
    end function;

    -- Scanner-x: Welt relativ zum Schiff, Schiff in der Mitte (128)
    function to_mm(a, ship : wx_t) return integer is
        variable d : wx_t;
    begin
        d := a - ship + to_unsigned(1024, 11);
        return to_integer(d(10 downto 3));
    end function;

    -- Scanner-y: Spielfeld 48..479 -> 0..35
    function to_my(y : integer) return integer is
    begin
        return clamp(((y - PF_TOP) * 85) / 1024, 0, 35);
    end function;

    function ship_wx(f : unsigned(14 downto 0)) return wx_t is
    begin
        return f(14 downto 4);
    end function;

begin

    I_PLL: PLL_25M port map(areset => '0', inclk0 => CLK_IN6, c0 => clk, locked => locked);

    VDAC_CLK <= not clk; -- Uebernahme in Pixelmitte, wie Suska-Videl (DOTCK <= not VBASE_CLK)

    P_SYNC: process(clk)
    begin
        if rising_edge(clk) then
            rstc_s <= rstc_s(0) & RESET_COREn;
            rsts_s <= rsts_s(0) & RESETn;
            cfg_s1 <= CONFIG;
            cfg_s2 <= cfg_s1;
        end if;
    end process;

    rst <= not locked or not rstc_s(1) or not rsts_s(1);

    I_IKBD: entity work.IKBD
        generic map(INIT_WAIT_FRAMES => INIT_WAIT_FRAMES, MOUSE => false)
        port map(
            clk => clk, rst => rst, frame_tick => frame_tick,
            rxd => KEYB_RxD, txd => KEYB_TxD,
            keys => keys, joy0 => joy0, joy1 => joy1,
            mouse_strobe => open, mouse_dx => open, mouse_dy => open, mouse_btn => open,
            rx_strobe => rx_strobe, rx_byte => open);

    I_DRIVE: entity work.DRIVE_INPUT
        port map(
            clk => clk, rst => rst, frame_tick => frame_tick, joy0 => joy0, joy1 => joy1,
            up => j_up, down => j_down, left => j_left, right => j_right, fire => j_fire,
            delta => drv_delta, det => drv_det);

    I_SOUND: entity work.GF_SOUND
        port map(
            clk => clk, rst => rst, enable => cfg_s2(10), frame_tick => frame_tick,
            snd_start => snd_start, snd_id => snd_id,
            DAC_SCLK => DAC_SCLK, DAC_SDATA => DAC_SDATA, DAC_SYNCn => DAC_SYNCn, DAC_LDACn => DAC_LDACn);

    ------------------------------------------------------------------
    -- Zaehler; frame_tick am Ende der letzten sichtbaren Zeile
    ------------------------------------------------------------------
    P_TIMING: process(clk)
    begin
        if rising_edge(clk) then
            frame_tick <= '0';
            if locked = '0' then
                hcnt <= 0; vcnt <= 0;
            elsif hcnt = H_TOTAL - 1 then
                hcnt <= 0;
                if vcnt = V_TOTAL - 1 then vcnt <= 0; else vcnt <= vcnt + 1; end if;
                if vcnt = V_VIS - 1 or (SIM_FAST_TICK and sim_hold = '0') then frame_tick <= '1'; end if;
            else
                hcnt <= hcnt + 1;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Spiel-Engine: laeuft nach jedem Bild einmal durch alle Schritte
    ------------------------------------------------------------------
    P_GAME: process(clk)
        variable up, down, left, right, fire, bomb, user, fire_edge : std_logic;
        variable v, w, d, dx, dy, t, f : integer;
        variable sw      : wx_t;
        variable s_on    : boolean;
        variable s_id    : integer range 0 to 15;
        variable hit     : boolean;
        variable sh      : unsigned(43 downto 0);
        variable cnt     : integer range 0 to NE;

        procedure sound(id : integer) is
        begin
            if not s_on or id > s_id then s_on := true; s_id := id; end if;
        end procedure;

        procedure explode(ax : wx_t; ay : integer) is
            variable k : integer;
        begin
            k := -1;
            for i in NX - 1 downto 0 loop
                if x_on(i) = '0' then k := i; end if;
            end loop;
            if k >= 0 then
                x_on(k) <= '1'; x_x(k) <= ax; x_y(k) <= clamp(ay, 0, 479); x_r(k) <= 1;
            end if;
        end procedure;

        procedure add_score(p : integer) is
        begin
            score <= clamp(score + p, 0, 999999);
        end procedure;

        -- Spielfeld auf Anfang; ov = '1': kein Spiel (Titelbild)
        procedure clear_field(ov : std_logic) is
        begin
            e_on <= (others => '0'); b_on <= (others => '0'); u_on <= (others => '0'); x_on <= (others => '0');
            for k in 0 to NC - 1 loop
                c_x(k) <= to_unsigned(100 + k * 340, 11); c_y(k) <= COL_Y; c_st(k) <= CS_WALK;
            end loop;
            c_alive <= (others => '1'); c_tg <= (others => '0'); c_dir <= "010110";
            ship_xf <= to_unsigned(1024 * 16, 15); ship_y <= 240; ship_vx <= 0; ship_dir <= '1'; ship_scr <= 140;
            dead_tmr <= 0; inv_tmr <= 0; lives <= 3; bombs <= 3; flash <= 0;
            wave <= 1; w_total <= 10; w_spawned <= 0; spawn_tmr <= 60; wave_pause <= 0;
            score <= 0; extra_at <= 10000; over <= ov;
            cheated <= '0'; skip_req <= '0';
        end procedure;

        -- nach clear_field: Spiel mit Cheat, wenn der Code eingegeben wurde
        procedure cheat_start is
        begin
            if sec_armed = '1' then
                lives <= LIVES_C; cheated <= '1';
            end if;
        end procedure;

        -- Schiff getroffen
        procedure ship_hit is
        begin
            if dead_tmr = 0 and inv_tmr = 0 and over = '0' then
                dead_tmr <= 150;
                if lives > 0 then lives <= lives - 1; end if;
                explode(wadd(ship_wx(ship_xf), 24), ship_y + 10);
                sound(4);
                for k in 0 to NC - 1 loop
                    if c_st(k) = CS_SHIP then c_st(k) <= CS_FALL; c_fy0(k) <= c_y(k); c_vy(k) <= 0; end if;
                end loop;
            end if;
        end procedure;

        -- Gegner i zerstoert
        procedure kill_enemy(i : integer) is
            variable tg : integer range 0 to 7;
        begin
            e_on(i) <= '0';
            add_score(150);
            explode(wadd(e_x(i), 12), e_y(i) + 10);
            sound(1);
            tg := e_tgt(i);
            if tg < NC then
                c_tg(tg) <= '0';
                if e_st(i) = ST_LIFT and c_st(tg) = CS_CARRY then
                    c_st(tg) <= CS_FALL; c_fy0(tg) <= c_y(tg); c_vy(tg) <= 0;
                end if;
            end if;
        end procedure;
    begin
        if rising_edge(clk) then
            lfsr <= lfsr(14 downto 0) & (lfsr(15) xor lfsr(13) xor lfsr(12) xor lfsr(10));
            if rx_strobe = '1' then act_cnt <= 7; end if;
            snd_start <= '0';
            hs_check <= '0'; hs_inv <= '0';
            s_on := false; s_id := 0;

            armed_old <= sec_armed;
            if sec_armed = '1' and armed_old = '0' then sound(14); end if;
            if hs_egg = '1' then sound(11); end if;
            if sec_skip = '1' then skip_req <= '1'; end if;

            if rst = '1' then
                clear_field('1');
                mode <= M_TITLE; idle_cnt <= 0; over_tmr <= 0; over_tab <= '0'; hs_inv_old <= '0';
                eng <= E_IDLE; fire_old <= '0'; bomb_old <= '0';
                shot_req <= '0'; bomb_req <= '0'; bomb_now <= '0';
            else
                case eng is
                    when E_IDLE =>
                        if frame_tick = '1' then
                            fcnt <= fcnt + 1;
                            if fcnt(4 downto 0) = 0 then hb <= not hb; end if;
                            if act_cnt /= 0 and rx_strobe = '0' then act_cnt <= act_cnt - 1; end if;
                            eng <= E_INPUT;
                        end if;

                    ----------------------------------------------------------
                    when E_INPUT =>
                        up    := keys(16#48#) or keys(16#11#) or j_up;
                        down  := keys(16#50#) or keys(16#1F#) or j_down;
                        left  := keys(16#4B#) or keys(16#1E#) or j_left;
                        right := keys(16#4D#) or keys(16#20#) or j_right;
                        fire  := keys(16#39#) or j_fire;
                        bomb  := keys(16#30#) or keys(16#1C#);
                        fire_edge := fire and not fire_old;
                        fire_old <= fire;
                        bomb_old <= bomb;
                        shot_req <= '0'; bomb_req <= '0';

                        user := '0';
                        if keys /= (keys'range => '0') or j_up = '1' or j_down = '1' or j_left = '1' or
                           j_right = '1' or j_fire = '1' or drv_delta /= 0 then
                            user := '1';
                        end if;
                        if user = '1' then idle_cnt <= 0;
                        elsif idle_cnt < 4 * IDLE_FR then idle_cnt <= idle_cnt + 1;
                        end if;

                        hs_inv_old <= hs_entry;
                        case mode is
                            when M_TITLE =>
                                if fire_edge = '1' then
                                    clear_field('0'); mode <= M_PLAY; cheat_start;
                                elsif idle_cnt >= IDLE_FR then
                                    clear_field('0'); mode <= M_DEMO;
                                end if;
                            when M_PLAY =>
                                if fire_edge = '1' then shot_req <= '1'; end if;
                                if bomb = '1' and bomb_old = '0' then bomb_req <= '1'; end if;
                                if idle_cnt >= 4 * IDLE_FR then
                                    clear_field('0'); mode <= M_DEMO;
                                end if;
                            when M_DEMO =>
                                if fire_edge = '1' then
                                    clear_field('0'); mode <= M_PLAY; cheat_start;
                                elsif user = '1' then
                                    clear_field('1'); mode <= M_TITLE;
                                end if;
                            when M_OVER =>
                                -- Punkte pruefen, solange noch GAME OVER steht
                                if over_tmr = 5 and over_tab = '0' and cheated = '0' then hs_check <= '1'; end if;
                                if over_tmr = 1 then over_tab <= '1'; end if;
                                if over_tmr /= 0 then
                                    over_tmr <= over_tmr - 1;
                                elsif hs_entry = '1' then
                                    hs_inv <= '1'; hs_fire <= fire_edge;
                                elsif hs_inv_old = '1' then
                                    over_tmr <= 45; -- Eingabe gerade beendet: Feuer kurz sperren
                                elsif fire_edge = '1' then
                                    clear_field('0'); mode <= M_PLAY; cheat_start;
                                elsif idle_cnt >= IDLE_FR then
                                    clear_field('0'); mode <= M_DEMO;
                                end if;
                        end case;

                        -- Vorfuehrung: Autopilot jagt den naechsten Gegner
                        if mode = M_DEMO then
                            up := '0'; down := '0'; left := '0'; right := '0';
                            if au_tmr /= 0 then au_tmr <= au_tmr - 1; end if;
                            if au_have = '1' then
                                dx := wdiff(au_x, ship_wx(ship_xf));
                                dy := (au_y + au_off) - ship_y;
                                if dx > 260 then right := '1';
                                elsif dx < -260 then left := '1';
                                elsif dx > 0 and ship_dir = '0' then right := '1';
                                elsif dx < 0 and ship_dir = '1' then left := '1';
                                end if;
                                if dy > 3 then down := '1'; elsif dy < -3 then up := '1'; end if;
                                if abs dy < 8 and au_tmr = 0 and abs dx < 400 and
                                   ((dx > 0 and ship_dir = '1') or (dx < 0 and ship_dir = '0')) then
                                    shot_req <= '1'; au_tmr <= 7;
                                end if;
                            end if;
                            if fcnt(3 downto 0) = 0 then
                                au_off <= to_integer(signed(lfsr(3 downto 0))) / 2 * 3 / 2;
                            end if;
                        end if;

                        -- Schiff steuern
                        if over = '0' and dead_tmr = 0 then
                            v := ship_vx;
                            if right = '1' and left = '0' then
                                ship_dir <= '1'; v := v + 3;
                            elsif left = '1' and right = '0' then
                                ship_dir <= '0'; v := v - 3;
                            elsif v > 1 then v := v - 2;
                            elsif v < -1 then v := v + 2;
                            else v := 0;
                            end if;
                            v := clamp(v, -VX_MAX, VX_MAX);
                            ship_vx <= v;
                            ship_xf <= unsigned(signed(ship_xf) + to_signed(v, 15));
                            w := ship_y - drv_delta * 6;
                            if up = '1' then w := w - 4; end if;
                            if down = '1' then w := w + 4; end if;
                            ship_y <= clamp(w, SHIP_YMIN, SHIP_YMAX);
                        end if;
                        eng <= E_CAM;

                    ----------------------------------------------------------
                    when E_CAM =>
                        -- Schiff gleitet auf ein Drittel vom Rand, in den es nicht fliegt
                        if ship_dir = '1' then w := 140; else w := 640 - 140 - SHIP_W; end if;
                        v := ship_scr;
                        if v < w then v := clamp(v + 6, 0, w); elsif v > w then v := clamp(v - 6, w, 640); end if;
                        ship_scr <= v;
                        cam_x <= ship_wx(ship_xf) - to_unsigned(v, 11);
                        -- Strahl abfeuern
                        if shot_req = '1' and dead_tmr = 0 and over = '0' then
                            f := -1;
                            for k in NB - 1 downto 0 loop
                                if b_on(k) = '0' then f := k; end if;
                            end loop;
                            if f >= 0 then
                                b_on(f) <= '1'; b_dir(f) <= ship_dir; b_y(f) <= ship_y + 10; b_tmr(f) <= 16;
                                if ship_dir = '1' then
                                    b_x(f) <= wadd(ship_wx(ship_xf), SHIP_W);
                                else
                                    b_x(f) <= wadd(ship_wx(ship_xf), -BEAM_LEN);
                                end if;
                                sound(0);
                            end if;
                        end if;
                        -- Bombe
                        bomb_now <= '0';
                        if bomb_req = '1' and bombs /= 0 and dead_tmr = 0 and over = '0' then
                            bombs <= bombs - 1; bomb_now <= '1'; flash <= 6; sound(7);
                        elsif flash /= 0 then
                            flash <= flash - 1;
                        end if;
                        eng <= E_BEAM;

                    when E_BEAM =>
                        for k in 0 to NB - 1 loop
                            if b_on(k) = '1' then
                                if b_tmr(k) = 0 then
                                    b_on(k) <= '0';
                                else
                                    b_tmr(k) <= b_tmr(k) - 1;
                                    if b_dir(k) = '1' then b_x(k) <= wadd(b_x(k), 24); else b_x(k) <= wadd(b_x(k), -24); end if;
                                end if;
                            end if;
                        end loop;
                        eng <= E_EN; idx <= 0; sub <= 0;
                        au_bd <= 2047; au_bi <= NE;

                    ----------------------------------------------------------
                    -- Gegner: Treffer pruefen (sub 0), dann bewegen (sub 1)
                    when E_EN =>
                        if e_on(idx) = '0' or over = '1' then
                            sub <= 0;
                            if idx = NE - 1 then eng <= E_COL; idx <= 0; else idx <= idx + 1; end if;
                        elsif sub = 0 then
                            sub <= 1;
                            hit := false;
                            -- Bombe
                            if bomb_now = '1' and e_vis(idx) = '1' then hit := true; end if;
                            -- Strahlen
                            for k in 0 to NB - 1 loop
                                d := wdiff(e_x(idx), b_x(k));
                                if b_on(k) = '1' and d > -EN_W and d < BEAM_LEN and
                                   b_y(k) + 1 >= e_y(idx) and b_y(k) < e_y(idx) + EN_H then
                                    hit := true; b_on(k) <= '0';
                                end if;
                            end loop;
                            -- Zusammenstoss mit dem Schiff
                            d := wdiff(e_x(idx), ship_wx(ship_xf));
                            if not hit and dead_tmr = 0 and inv_tmr = 0 and d > -EN_W and d < SHIP_W - 2 and
                               e_y(idx) < ship_y + SHIP_H - 1 and e_y(idx) + EN_H > ship_y + 1 then
                                hit := true; ship_hit;
                            end if;
                            if hit then
                                kill_enemy(idx); sub <= 0;
                                if idx = NE - 1 then eng <= E_COL; idx <= 0; else idx <= idx + 1; end if;
                            else
                                -- naechster Gegner fuer den Autopiloten
                                if abs d < au_bd then au_bd <= abs d; au_bi <= idx; end if;
                            end if;
                        else
                            sub <= 0;
                            t := e_tgt(idx);
                            if e_kind(idx) = '1' or c_alive = (c_alive'range => '0') then
                                -- Jaeger: verfolgt das Schiff
                                if e_kind(idx) = '0' then
                                    e_kind(idx) <= '1'; sound(10);
                                    if t < NC then c_tg(t) <= '0'; end if;
                                    e_tgt(idx) <= 7;
                                end if;
                                w := clamp(3 + wave / 2, 3, 7);
                                dx := wdiff(ship_wx(ship_xf), e_x(idx));
                                if dead_tmr /= 0 then dx := -dx; end if;
                                if fcnt(0) = '1' then
                                    e_vx(idx) <= clamp(e_vx(idx) + sgn(dx), -w, w);
                                end if;
                                e_x(idx) <= wadd(e_x(idx), e_vx(idx));
                                dy := ship_y - e_y(idx);
                                v := e_y(idx) + 2 * sgn(dy);
                                if lfsr(2 downto 0) = "000" then v := v + 3; elsif lfsr(2 downto 0) = "001" then v := v - 3; end if;
                                e_y(idx) <= clamp(v, PF_TOP + 2, GROUND_Y - EN_H - 2);
                            else
                                w := clamp(1 + wave / 3, 1, 3); -- Tempo
                                case e_st(idx) is
                                    when ST_SEEK =>
                                        if t >= NC then
                                            -- freien Siedler suchen
                                            f := 7;
                                            for k in NC - 1 downto 0 loop
                                                if c_alive(k) = '1' and c_tg(k) = '0' and c_st(k) = CS_WALK then f := k; end if;
                                            end loop;
                                            if f < NC and lfsr(1 downto 0) = "00" then
                                                e_tgt(idx) <= f; c_tg(f) <= '1';
                                            end if;
                                            -- herumtreiben
                                            if e_vx(idx) = 0 then e_vx(idx) <= 1; end if;
                                            e_x(idx) <= wadd(e_x(idx), e_vx(idx));
                                            if lfsr(6 downto 0) = "0000000" then e_vx(idx) <= -e_vx(idx); end if;
                                            v := e_y(idx);
                                            if v < e_hov(idx) then v := v + 1; elsif v > e_hov(idx) then v := v - 1; end if;
                                            e_y(idx) <= v;
                                        else
                                            dx := wdiff(c_x(t), e_x(idx)) - 7;
                                            if c_alive(t) = '0' or c_st(t) /= CS_WALK then
                                                e_tgt(idx) <= 7; c_tg(t) <= '0';
                                            elsif abs dx <= w then
                                                e_x(idx) <= wadd(c_x(t), -7);
                                                e_st(idx) <= ST_DOWN;
                                            else
                                                e_x(idx) <= wadd(e_x(idx), w * sgn(dx));
                                            end if;
                                            v := e_y(idx);
                                            if v < e_hov(idx) then v := v + 1; elsif v > e_hov(idx) then v := v - 1; end if;
                                            e_y(idx) <= v;
                                        end if;
                                    when ST_DOWN =>
                                        if t >= NC then
                                            e_st(idx) <= ST_SEEK;
                                        elsif c_alive(t) = '0' or c_st(t) /= CS_WALK then
                                            e_st(idx) <= ST_SEEK; e_tgt(idx) <= 7; c_tg(t) <= '0';
                                        else
                                            e_x(idx) <= wadd(c_x(t), -7);
                                            if e_y(idx) + EN_H >= c_y(t) then
                                                -- Siedler packen
                                                c_st(t) <= CS_CARRY;
                                                e_st(idx) <= ST_LIFT;
                                                sound(2);
                                            else
                                                e_y(idx) <= e_y(idx) + 2;
                                            end if;
                                        end if;
                                    when others => -- ST_LIFT
                                        if t >= NC then
                                            e_st(idx) <= ST_SEEK;
                                        else
                                            v := e_y(idx);
                                            if fcnt(0) = '1' or wave > 3 then v := v - 1; end if;
                                            e_y(idx) <= v;
                                            c_x(t) <= wadd(e_x(idx), 7); c_y(t) <= v + EN_H;
                                            if v <= PF_TOP + 2 then
                                                -- oben angekommen: Siedler verloren, Jaeger entsteht
                                                c_alive(t) <= '0'; c_tg(t) <= '0';
                                                e_kind(idx) <= '1'; e_st(idx) <= ST_SEEK; e_tgt(idx) <= 7;
                                                e_vx(idx) <= 0;
                                                sound(3);
                                            end if;
                                        end if;
                                end case;
                            end if;
                            if idx = NE - 1 then eng <= E_COL; idx <= 0; else idx <= idx + 1; end if;
                        end if;

                    ----------------------------------------------------------
                    when E_COL =>
                        if idx = 0 then
                            -- Ziel fuer den Autopiloten
                            if au_bi < NE then
                                au_have <= '1'; au_x <= wadd(e_x(au_bi), 12 - 24); au_y <= e_y(au_bi);
                            else
                                au_have <= '0';
                            end if;
                        end if;
                        if c_alive(idx) = '1' then
                            case c_st(idx) is
                                when CS_WALK =>
                                    if fcnt(1 downto 0) = "00" then
                                        if c_dir(idx) = '1' then c_x(idx) <= wadd(c_x(idx), 1); else c_x(idx) <= wadd(c_x(idx), -1); end if;
                                        if lfsr(6 downto 1) = "000000" then c_dir(idx) <= not c_dir(idx); end if;
                                    end if;
                                when CS_FALL =>
                                    v := c_vy(idx);
                                    if fcnt(0) = '1' and v < 6 then v := v + 1; end if;
                                    c_vy(idx) <= v;
                                    d := wdiff(c_x(idx), ship_wx(ship_xf));
                                    if over = '0' and dead_tmr = 0 and d > -10 and d < SHIP_W and
                                       c_y(idx) + 18 >= ship_y and c_y(idx) < ship_y + SHIP_H then
                                        -- aufgefangen
                                        c_st(idx) <= CS_SHIP; add_score(250); sound(8);
                                    elsif c_y(idx) + v >= COL_Y then
                                        c_y(idx) <= COL_Y;
                                        if c_fy0(idx) >= SAFE_FALL then
                                            c_st(idx) <= CS_WALK; add_score(250); sound(8);
                                        else
                                            c_alive(idx) <= '0'; c_tg(idx) <= '0';
                                            explode(wadd(c_x(idx), 5), COL_Y + 9); sound(3);
                                        end if;
                                    else
                                        c_y(idx) <= c_y(idx) + v;
                                    end if;
                                when CS_SHIP =>
                                    c_x(idx) <= wadd(ship_wx(ship_xf), 19);
                                    v := ship_y + SHIP_H;
                                    if v >= COL_Y - 1 then
                                        c_y(idx) <= COL_Y; c_st(idx) <= CS_WALK; add_score(250); sound(8);
                                    else
                                        c_y(idx) <= v;
                                    end if;
                                when others => null; -- getragen: der Greifer bewegt ihn
                            end case;
                        end if;
                        if idx = NC - 1 then eng <= E_BUL; idx <= 0; else idx <= idx + 1; end if;

                    ----------------------------------------------------------
                    when E_BUL =>
                        for k in 0 to NU - 1 loop
                            if u_on(k) = '1' then
                                if u_tmr(k) = 0 or over = '1' then
                                    u_on(k) <= '0';
                                else
                                    u_tmr(k) <= u_tmr(k) - 1;
                                    u_xf(k) <= unsigned(signed(u_xf(k)) + to_signed(u_vx(k), 13));
                                    v := u_yf(k) + u_vy(k);
                                    if v < PF_TOP * 4 or v > GROUND_Y * 4 then u_on(k) <= '0'; else u_yf(k) <= v; end if;
                                    d := wdiff(u_xf(k)(12 downto 2), ship_wx(ship_xf));
                                    if d >= 2 and d < SHIP_W - 4 and u_yf(k) / 4 >= ship_y + 4 and u_yf(k) / 4 < ship_y + SHIP_H - 4 then
                                        u_on(k) <= '0'; ship_hit;
                                    end if;
                                end if;
                            end if;
                        end loop;
                        eng <= E_FIRE;

                    when E_FIRE =>
                        -- ein zufaelliger Greifer im Bild schiesst ab und zu auf das Schiff
                        eng <= E_XPL;
                        t := to_integer(unsigned(lfsr(2 downto 0)));
                        if over = '0' and dead_tmr = 0 and e_on(t) = '1' and e_vis(t) = '1' and e_kind(t) = '0' and
                           to_integer(unsigned(lfsr(12 downto 5))) < 4 + 2 * wave then
                            f := -1;
                            for k in NU - 1 downto 0 loop
                                if u_on(k) = '0' then f := k; end if;
                            end loop;
                            if f >= 0 then
                                dx := wdiff(wadd(ship_wx(ship_xf), 24), wadd(e_x(t), 12));
                                dy := (ship_y + 10) - (e_y(t) + 10);
                                v := clamp(dx / 32, -8, 8); w := clamp(dy / 32, -8, 8);
                                if v = 0 and w = 0 then w := 4; end if;
                                u_on(f) <= '1'; u_tmr(f) <= 180;
                                u_xf(f) <= wadd(e_x(t), 12) & "00"; u_yf(f) <= (e_y(t) + 10) * 4;
                                u_vx(f) <= v; u_vy(f) <= w;
                            end if;
                        end if;

                    when E_XPL =>
                        for k in 0 to NX - 1 loop
                            if x_on(k) = '1' then
                                if x_r(k) >= 22 then x_on(k) <= '0'; else x_r(k) <= x_r(k) + 1; end if;
                            end if;
                        end loop;
                        eng <= E_SPAWN;

                    ----------------------------------------------------------
                    when E_SPAWN =>
                        eng <= E_WAVE;
                        cnt := 0;
                        for k in 0 to NE - 1 loop
                            if e_on(k) = '1' then cnt := cnt + 1; end if;
                        end loop;
                        if over = '0' and wave_pause = 0 then
                            if spawn_tmr /= 0 then
                                spawn_tmr <= spawn_tmr - 1;
                            elsif w_spawned < w_total and cnt < clamp(3 + wave, 3, NE) then
                                f := -1;
                                for k in NE - 1 downto 0 loop
                                    if e_on(k) = '0' then f := k; end if;
                                end loop;
                                if f >= 0 then
                                    -- weit weg vom Schiff auftauchen
                                    sw := ship_wx(ship_xf) + to_unsigned(700, 11) + resize(unsigned(lfsr(9 downto 0)), 11);
                                    e_on(f) <= '1'; e_x(f) <= sw; e_y(f) <= PF_TOP + 8 + to_integer(unsigned(lfsr(5 downto 0)));
                                    e_hov(f) <= 150 + to_integer(unsigned(lfsr(13 downto 7)));
                                    e_st(f) <= ST_SEEK; e_tgt(f) <= 7;
                                    if lfsr(15) = '1' then e_vx(f) <= 1; else e_vx(f) <= -1; end if;
                                    if c_alive = (c_alive'range => '0') then e_kind(f) <= '1'; else e_kind(f) <= '0'; end if;
                                    w_spawned <= w_spawned + 1;
                                    spawn_tmr <= clamp(70 - 5 * wave, 20, 70) + to_integer(unsigned(lfsr(14 downto 10)));
                                end if;
                            end if;
                        end if;

                    when E_WAVE =>
                        eng <= E_SCR; idx <= 0;
                        if inv_tmr /= 0 then inv_tmr <= inv_tmr - 1; end if;
                        if score >= extra_at then
                            extra_at <= extra_at + 10000;
                            if lives < 9 then lives <= lives + 1; end if;
                            sound(9);
                        end if;
                        if over = '0' then
                            if dead_tmr /= 0 then
                                dead_tmr <= dead_tmr - 1;
                                if dead_tmr = 61 then
                                    if lives = 0 then
                                        -- Spiel vorbei
                                        over <= '1'; sound(6);
                                        if mode = M_DEMO then
                                            clear_field('1'); mode <= M_TITLE; idle_cnt <= 0;
                                        else
                                            mode <= M_OVER; over_tmr <= 180; over_tab <= '0';
                                        end if;
                                    else
                                        ship_y <= 240; ship_vx <= 0; u_on <= (others => '0');
                                    end if;
                                elsif dead_tmr = 1 then
                                    inv_tmr <= 90;
                                end if;
                            elsif skip_req = '1' and mode = M_PLAY then
                                -- Cheat: alle Gegner weg, naechste Welle
                                skip_req <= '0'; cheated <= '1';
                                e_on <= (others => '0'); b_on <= (others => '0'); u_on <= (others => '0');
                                c_tg <= (others => '0');
                                for k in 0 to NC - 1 loop
                                    if c_st(k) = CS_CARRY then
                                        c_st(k) <= CS_FALL; c_fy0(k) <= c_y(k); c_vy(k) <= 0;
                                    end if;
                                end loop;
                                w_spawned <= w_total; wave_pause <= 1; sound(5);
                            elsif wave_pause /= 0 then
                                wave_pause <= wave_pause - 1;
                                if wave_pause = 1 then
                                    -- naechste Welle
                                    if wave < 99 then wave <= wave + 1; end if;
                                    w_total <= clamp(10 + 2 * wave, 10, 40);
                                    w_spawned <= 0; spawn_tmr <= 60;
                                    if (wave mod 5) = 0 then
                                        -- alle fuenf Wellen kommen neue Siedler
                                        for k in 0 to NC - 1 loop
                                            if c_alive(k) = '0' then
                                                c_alive(k) <= '1'; c_st(k) <= CS_WALK; c_y(k) <= COL_Y;
                                                c_x(k) <= to_unsigned(100 + k * 340, 11);
                                            end if;
                                        end loop;
                                    end if;
                                end if;
                            elsif w_spawned = w_total and e_on = (e_on'range => '0') then
                                -- Welle geschafft: Bonus pro Siedler
                                v := 0;
                                for k in 0 to NC - 1 loop
                                    if c_alive(k) = '1' then v := v + 100; end if;
                                end loop;
                                add_score(v * clamp(wave, 1, 5));
                                wave_pause <= 150; b_on <= (others => '0'); u_on <= (others => '0');
                                sound(5);
                            end if;
                        end if;

                    ----------------------------------------------------------
                    -- Bildschirm- und Scannerpositionen fuer den Bildaufbau
                    when E_SCR =>
                        sw := ship_wx(ship_xf);
                        if idx < NE then
                            e_sx(idx) <= to_scr(e_x(idx), cam_x, EN_W);
                            if e_on(idx) = '1' and to_scr(e_x(idx), cam_x, EN_W) /= -32 then e_vis(idx) <= '1'; else e_vis(idx) <= '0'; end if;
                            e_mx(idx) <= to_mm(e_x(idx), sw); e_my(idx) <= to_my(e_y(idx));
                        end if;
                        if idx < NC then
                            c_sx(idx) <= to_scr(c_x(idx), cam_x, 10);
                            if c_alive(idx) = '1' and to_scr(c_x(idx), cam_x, 10) /= -32 then c_vis(idx) <= '1'; else c_vis(idx) <= '0'; end if;
                            c_mx(idx) <= to_mm(c_x(idx), sw); c_my(idx) <= to_my(c_y(idx));
                        end if;
                        if idx < NB then
                            d := wdiff(b_x(idx), cam_x);
                            b_sx1(idx) <= clamp(d, -32, 703); b_sx2(idx) <= clamp(d + BEAM_LEN - 1, -32, 703);
                            if b_on(idx) = '1' and d > -BEAM_LEN and d < 640 then b_vis(idx) <= '1'; else b_vis(idx) <= '0'; end if;
                        end if;
                        if idx < NU then
                            u_sx(idx) <= to_scr(u_xf(idx)(12 downto 2), cam_x, 3);
                            if u_on(idx) = '1' and to_scr(u_xf(idx)(12 downto 2), cam_x, 3) /= -32 then u_vis(idx) <= '1'; else u_vis(idx) <= '0'; end if;
                        end if;
                        if idx < NX then
                            d := wdiff(x_x(idx), cam_x);
                            x_sx(idx) <= clamp(d, -32, 703);
                            if x_on(idx) = '1' and d > -32 and d < 672 then x_vis(idx) <= '1'; else x_vis(idx) <= '0'; end if;
                        end if;
                        if idx = 0 then
                            s_my <= to_my(ship_y);
                            win_mx <= to_mm(cam_x, sw);
                            if over = '0' and (dead_tmr = 0 or (dead_tmr <= 60 and fcnt(2) = '0')) and
                               (inv_tmr = 0 or fcnt(2) = '0') then
                                ship_show <= '1';
                            else
                                ship_show <= '0';
                            end if;
                        end if;
                        if idx = NE - 1 then
                            eng <= E_BCD;
                            bcd_sh <= (others => '0');
                            bcd_sh(19 downto 0) <= to_unsigned(score, 20);
                            bcd_cnt <= 20;
                        else
                            idx <= idx + 1;
                        end if;

                    when E_BCD =>
                        -- Binaer -> BCD (double dabble), ein Bit pro Takt
                        if bcd_cnt = 0 then
                            for k in 0 to 5 loop
                                score_bcd(k) <= to_integer(bcd_sh(23 + 4 * k downto 20 + 4 * k));
                            end loop;
                            eng <= E_DONE;
                        else
                            sh := bcd_sh;
                            for k in 0 to 5 loop
                                if sh(23 + 4 * k downto 20 + 4 * k) >= 5 then
                                    sh(23 + 4 * k downto 20 + 4 * k) := sh(23 + 4 * k downto 20 + 4 * k) + 3;
                                end if;
                            end loop;
                            bcd_sh <= sh(42 downto 0) & '0';
                            bcd_cnt <= bcd_cnt - 1;
                        end if;

                    when E_DONE =>
                        eng <= E_IDLE;
                end case;
            end if;

            if s_on then
                snd_start <= '1'; snd_id <= s_id;
            end if;
        end if;
    end process;

    LED1 <= hb;
    LED2 <= '1' when act_cnt /= 0 else '0';
    LED3 <= drv_det(0) or drv_det(1);
    LED4 <= not locked;

    ------------------------------------------------------------------
    -- Texte: Titel, "PRESS BUTTON TO PLAY", "GAME OVER", Welle, Neustart
    ------------------------------------------------------------------
    msg_big   <= 0 when hs_show = '1' or sec_cred = '1' else
                 8  when mode = M_TITLE else
                 1  when mode = M_OVER else
                 11 when dead_tmr /= 0 and dead_tmr <= 60 and over = '0' else
                 10 when wave_pause /= 0 and over = '0' else 0;
    msg_small <= 0 when sec_cred = '1' else
                 2 when hb = '1' and (mode = M_TITLE or mode = M_DEMO or (mode = M_OVER and over_tmr = 0 and hs_entry = '0')) else 0;

    ------------------------------------------------------------------
    -- Bestenliste: im Titelbild nach der halben Leerlaufzeit und nach
    -- GAME OVER; Datei GRENZFLU.HIG auf der SD-Karte
    ------------------------------------------------------------------
    hs_show <= '1' when (mode = M_TITLE and idle_cnt >= IDLE_FR / 2 and sec_cred = '0') or (mode = M_OVER and over_tab = '1') else '0';
    G_HS_SCORE: for i in 0 to 5 generate
        hs_score(4 * i + 3 downto 4 * i) <= std_logic_vector(to_unsigned(score_bcd(i), 4));
    end generate;

    hs_left  <= keys(16#4B#) or keys(16#1E#) or j_left;
    hs_right <= keys(16#4D#) or keys(16#20#) or j_right;

    I_HS_STEP: entity work.HS_STEP
        port map(clk => clk, rst => rst, tick => frame_tick, left => hs_left, right => hs_right, delta => drv_delta,
                 step => hs_step);

    I_HISCORE: entity work.HISCORE
        generic map(FILE_NAME => "GRENZFLUHIG", TITLE => "GRENZFLUG", ENTRY_SEC => 2 * IDLE_SEC, PWR_WAIT => SD_PWR_WAIT)
        port map(clk => clk, rst => rst, hcnt => hcnt, vcnt => vcnt, score => hs_score, check => hs_check,
                 entry => hs_entry, in_v => hs_inv, step => hs_step, fire => hs_fire, show => hs_show,
                 pix => hs_pix, hl => hs_hl, box => hs_box, col => hs_col, egg => hs_egg,
                 SD_CDn => SDC1_CDn, SD_WP => SDC1_WP, SD_PWRn => SDC1_PWRn, SD_CSn => SDC1_CSn,
                 SD_CLK => SDC1_CLK, SD_MOSI => SDC1_MOSI, SD_MISO => SDC1_MISO);

    ------------------------------------------------------------------
    -- Cheats und Danksagung
    ------------------------------------------------------------------
    en_code <= '1' when mode = M_TITLE or mode = M_DEMO else '0';
    en_skip <= '1' when mode = M_PLAY else '0';
    en_cred <= '1' when mode = M_TITLE else '0';

    I_SECRETS: entity work.SECRETS
        port map(clk => clk, rst => rst, tick => frame_tick, keys => keys,
                 up => j_up, down => j_down, left => j_left, right => j_right,
                 en_code => en_code, en_skip => en_skip, en_credits => en_cred,
                 armed => sec_armed, skip => sec_skip, credits => sec_cred);

    I_CREDITS: entity work.CREDITS
        port map(clk => clk, hcnt => hcnt, vcnt => vcnt, show => sec_cred,
                 pix => cr_pix, hl => cr_hl, box => cr_box);

    I_TEXT: entity work.TEXT_OVERLAY
        port map(clk => clk, hcnt => hcnt, vcnt => vcnt, msg_big => msg_big, msg_small => msg_small,
                 pix => txt_pix, box => txt_box);

    ------------------------------------------------------------------
    -- Zeilenvorbereitung: welche Objekte schneiden die naechste Zeile,
    -- welche Grafikzeile gilt dort. Je Objektklasse ein Objekt pro Takt.
    ------------------------------------------------------------------
    P_PREP: process(clk)
        variable y, r, k, dy, q : integer;
        variable bits24 : std_logic_vector(23 downto 0);
    begin
        if rising_edge(clk) then
            if hcnt = 0 then
                if vcnt = V_TOTAL - 1 then p_y <= 0; else p_y <= vcnt + 1; end if;
                p_i <= 0;
            elsif p_i < 8 then
                y := p_y; k := p_i;
                -- Gegner
                r := y - e_y(k);
                if e_vis(k) = '1' and r >= 0 and r < EN_H then
                    n_e_on(k) <= '1';
                    if e_kind(k) = '1' then n_e_b(k) <= JAG_BMP(r / 2); else n_e_b(k) <= GRF_BMP(r / 2); end if;
                else
                    n_e_on(k) <= '0';
                end if;
                n_e_kd(k) <= e_kind(k); n_e_x(k) <= e_sx(k);
                -- Scanner: Gegner
                dy := y - (SCAN_Y + e_my(k));
                if e_on(k) = '1' and (dy = 0 or dy = 1) then n_me_on(k) <= '1'; else n_me_on(k) <= '0'; end if;
                n_me_x(k) <= SCAN_X + e_mx(k);
                -- Siedler
                if k < NC then
                    r := y - c_y(k);
                    if c_vis(k) = '1' and r >= 0 and r < 18 then n_c_on(k) <= '1'; n_c_b(k) <= COL_BMP(r / 2); else n_c_on(k) <= '0'; end if;
                    n_c_x(k) <= c_sx(k);
                    dy := y - (SCAN_Y + c_my(k));
                    if c_alive(k) = '1' and (dy = 0 or dy = 1) then n_mc_on(k) <= '1'; else n_mc_on(k) <= '0'; end if;
                    n_mc_x(k) <= SCAN_X + c_mx(k);
                end if;
                -- Strahlen
                if k < NB then
                    if b_vis(k) = '1' and (y = b_y(k) or y = b_y(k) + 1) then n_b_on(k) <= '1'; else n_b_on(k) <= '0'; end if;
                    n_b_x1(k) <= b_sx1(k); n_b_x2(k) <= b_sx2(k);
                end if;
                -- Kugeln
                if k < NU then
                    r := y - u_yf(k) / 4;
                    if u_vis(k) = '1' and r >= 0 and r < 3 then n_u_on(k) <= '1'; else n_u_on(k) <= '0'; end if;
                    n_u_x(k) <= u_sx(k);
                end if;
                -- Explosionen: acht Funken auf einem wachsenden Kreis
                if k < NX then
                    dy := y - x_y(k); r := x_r(k); q := r - r / 4;
                    n_x_on(2 * k) <= '0'; n_x_on(2 * k + 1) <= '0';
                    n_x_x(2 * k) <= x_sx(k); n_x_x(2 * k + 1) <= x_sx(k);
                    if x_vis(k) = '1' then
                        if dy = -r or dy = -r + 1 or dy = r or dy = r + 1 then
                            n_x_on(2 * k) <= '1';
                        elsif dy = -q or dy = -q + 1 or dy = q or dy = q + 1 then
                            n_x_on(2 * k) <= '1'; n_x_on(2 * k + 1) <= '1';
                            n_x_x(2 * k) <= x_sx(k) - q; n_x_x(2 * k + 1) <= x_sx(k) + q;
                        elsif dy = 0 or dy = 1 then
                            n_x_on(2 * k) <= '1'; n_x_on(2 * k + 1) <= '1';
                            n_x_x(2 * k) <= x_sx(k) - r; n_x_x(2 * k + 1) <= x_sx(k) + r;
                        end if;
                    end if;
                end if;
                -- Schiff
                if k = 0 then
                    r := y - ship_y;
                    if ship_show = '1' and r >= 0 and r < SHIP_H then
                        n_s_on <= '1';
                        bits24 := SHIP_BMP(r / 2);
                        if ship_dir = '0' then
                            for i in 0 to 23 loop n_s_b(i) <= bits24(23 - i); end loop;
                        else
                            n_s_b <= bits24;
                        end if;
                    else
                        n_s_on <= '0';
                    end if;
                    n_s_x <= ship_scr;
                    dy := y - (SCAN_Y + s_my);
                    if over = '0' and (dy = 0 or dy = 1) then n_ms_on <= '1'; else n_ms_on <= '0'; end if;
                end if;
                p_i <= p_i + 1;
            end if;
            if hcnt = H_TOTAL - 1 then
                c_e_on <= n_e_on; c_e_kd <= n_e_kd; c_e_x <= n_e_x; c_e_b <= n_e_b;
                c_c_on <= n_c_on; c_c_x <= n_c_x; c_c_b <= n_c_b;
                c_b_on <= n_b_on; c_b_x1 <= n_b_x1; c_b_x2 <= n_b_x2;
                c_u_on <= n_u_on; c_u_x <= n_u_x;
                c_x_on <= n_x_on; c_x_x <= n_x_x;
                c_me_on <= n_me_on; c_me_x <= n_me_x; c_mc_on <= n_mc_on; c_mc_x <= n_mc_x;
                c_s_on <= n_s_on; c_s_b <= n_s_b; c_s_x <= n_s_x; c_ms_on <= n_ms_on;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Gebirge: Kammhoehe fuer den Pixel zwei Takte voraus, linear
    -- zwischen den Stuetzstellen, so dass terr_top zu hcnt passt
    ------------------------------------------------------------------
    P_TERR: process(clk)
        variable wxv : wx_t;
        variable i   : integer range 0 to 63;
    begin
        if rising_edge(clk) then
            wxv := cam_x + to_unsigned(hcnt + 2, 11);
            i := to_integer(wxv(10 downto 5));
            t_a <= TERRAIN(i);
            t_b <= TERRAIN((i + 1) mod 64);
            t_fr <= to_integer(wxv(4 downto 0));
            terr_top <= t_a + ((t_b - t_a) * t_fr) / 32;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Bildaufbau in zwei Registerstufen: Stufe 1 bestimmt, was an diesem
    -- Pixel liegt, Stufe 2 waehlt die Farbe. Sync und DE laufen um dieselbe
    -- Stufe verzoegert mit.
    ------------------------------------------------------------------
    P_PIXEL: process(clk)
        variable x, y        : integer range 0 to 1023;
        variable xu, yu, su  : unsigned(9 downto 0);
        variable d           : integer;
        variable rr, gg, bb  : std_logic_vector(7 downto 0);
        variable pc          : std_logic_vector(23 downto 0);
        variable any         : boolean;
        variable kd          : std_logic;
        type pal_t is array (0 to 3) of std_logic_vector(23 downto 0);
        constant XPAL : pal_t := (x"FFFFFF", x"FFD040", x"FF6040", x"80F0FF");
    begin
        if rising_edge(clk) then
            ---------------- Stufe 1 ----------------
            x := hcnt; y := vcnt;
            xu := to_unsigned(x, 10); yu := to_unsigned(y, 10);

            -- Abendhimmel: oben tiefblau, unten violett-rosa
            s1_sky_r <= std_logic_vector(to_unsigned(8 + (y / 8), 8));
            s1_sky_g <= std_logic_vector(to_unsigned(4 + (y / 24), 8));
            s1_sky_b <= std_logic_vector(to_unsigned(36 + (y / 12), 8));
            -- Sterne ziehen langsamer vorbei (Parallaxe)
            su := xu + resize(cam_x(10 downto 2), 10);
            s1_star <= y >= PF_TOP and y < 380 and yu(1 downto 0) = "01" and su(2 downto 0) = "011" and
                       su(9 downto 3) = STARS(to_integer(yu(8 downto 2)));

            s1_hud     <= y < PF_TOP;
            s1_hudline <= y = PF_TOP - 2 or y = PF_TOP - 1;
            s1_scan_fr <= ((y = SCAN_Y - 2 or y = SCAN_Y + 38) and x >= SCAN_X - 2 and x <= SCAN_X + 257) or
                          ((x = SCAN_X - 2 or x = SCAN_X + 257) and y >= SCAN_Y - 2 and y <= SCAN_Y + 38);
            s1_scan_bg <= x >= SCAN_X and x < SCAN_X + 256 and y >= SCAN_Y and y < SCAN_Y + 37;
            -- Bildausschnitt im Scanner: Ecken oben und unten
            d := x - (SCAN_X + win_mx);
            s1_win <= (y = SCAN_Y or y = SCAN_Y + 36) and ((d >= 0 and d < 4) or (d >= 76 and d < 80));

            s1_mount <= y >= terr_top and y < GROUND_Y;
            s1_ridge <= y >= terr_top and y < terr_top + 2 and y < GROUND_Y;
            s1_gnd   <= y >= GROUND_Y;
            s1_gline <= y = GROUND_Y;

            -- Gegner
            for k in 0 to NE - 1 loop
                d := x - c_e_x(k);
                if c_e_on(k) = '1' and d >= 0 and d < EN_W then s1_ehit(k) <= '1'; else s1_ehit(k) <= '0'; end if;
                s1_eidx(k) <= (d mod 32) / 2;
            end loop;
            -- Siedler
            for k in 0 to NC - 1 loop
                d := x - c_c_x(k);
                if c_c_on(k) = '1' and d >= 0 and d < 10 then s1_chit(k) <= '1'; else s1_chit(k) <= '0'; end if;
                s1_cidx(k) <= (d mod 16) / 2;
            end loop;
            -- Schiff
            d := x - c_s_x;
            s1_shit <= c_s_on = '1' and d >= 0 and d < SHIP_W;
            s1_sidx <= (d mod 64) / 2;
            -- Strahlen
            any := false;
            for k in 0 to NB - 1 loop
                if c_b_on(k) = '1' and x >= c_b_x1(k) and x <= c_b_x2(k) then any := true; end if;
            end loop;
            s1_beam <= any;
            -- Kugeln
            any := false;
            for k in 0 to NU - 1 loop
                d := x - c_u_x(k);
                if c_u_on(k) = '1' and d >= 0 and d < 3 then any := true; end if;
            end loop;
            s1_bul <= any;
            -- Explosionen
            any := false; s1_xk <= 0;
            for k in 0 to 2 * NX - 1 loop
                d := x - c_x_x(k);
                if c_x_on(k) = '1' and d >= 0 and d < 2 then any := true; s1_xk <= k / 2; end if;
            end loop;
            s1_xpl <= any;
            -- Scanner-Punkte
            s1_mme <= false; s1_mmj <= false; s1_mmc <= false;
            for k in 0 to NE - 1 loop
                d := x - c_me_x(k);
                if c_me_on(k) = '1' and d >= 0 and d < 2 then
                    if e_kind(k) = '1' then s1_mmj <= true; else s1_mme <= true; end if;
                end if;
            end loop;
            for k in 0 to NC - 1 loop
                d := x - c_mc_x(k);
                if c_mc_on(k) = '1' and d >= 0 and d < 2 then s1_mmc <= true; end if;
            end loop;
            s1_mms <= c_ms_on = '1' and x >= SCAN_X + 127 and x < SCAN_X + 130;

            -- Anzeige: Punkte links, Leben/Bomben/Welle rechts
            s1_score <= false;
            if y >= 12 and y < 34 then
                for i in 0 to 5 loop
                    if digit_on(score_bcd(5 - i), x - (16 + i * 18), y - 12, 14, 22, 3) then
                        s1_score <= true;
                    end if;
                end loop;
            end if;
            -- Leben: kleine Schiffe
            d := x - 470;
            s1_life <= y >= 9 and y < 15 and d >= 0 and d < 16 * lives and (d mod 16) < 12 and
                       not ((d mod 16) >= 8 and (y = 9 or y = 14));
            -- Bomben: Rauten als kleine Quadrate
            d := x - 470;
            s1_bomb <= y >= 24 and y < 30 and d >= 0 and d < 8 * bombs and (d mod 8) < 5;
            -- Welle
            s1_wave <= y >= 12 and y < 30 and
                       (digit_on(wave / 10, x - 590, y - 12, 10, 18, 2) or digit_on(wave mod 10, x - 604, y - 12, 10, 18, 2));

            s1_txt  <= txt_pix = '1' or hs_pix = '1' or cr_pix = '1';
            if hs_pix = '1' then s1_col <= hs_col;
            elsif cr_pix = '1' and cr_hl = '1' then s1_col <= x"FFD040";
            else s1_col <= x"FFFFFF"; end if;
            s1_tbox <= txt_box = '1' or hs_box = '1' or cr_box = '1';
            s1_de <= hcnt < H_VIS and vcnt < V_VIS;
            if hcnt >= H_VIS + H_FP and hcnt < H_VIS + H_FP + H_SYNC then s1_hs <= '0'; else s1_hs <= '1'; end if;
            if vcnt >= V_VIS + V_FP and vcnt < V_VIS + V_FP + V_SYNC then s1_vs <= '0'; else s1_vs <= '1'; end if;

            ---------------- Stufe 2 ----------------
            rr := s1_sky_r; gg := s1_sky_g; bb := s1_sky_b;
            if s1_star then rr := x"C0"; gg := x"C0"; bb := x"E0"; end if;
            if s1_mount then rr := x"48"; gg := x"28"; bb := x"70"; end if;
            if s1_ridge then rr := x"90"; gg := x"60"; bb := x"C0"; end if;
            if s1_gnd then rr := x"24"; gg := x"18"; bb := x"34"; end if;
            if s1_gline then rr := x"70"; gg := x"50"; bb := x"90"; end if;
            if flash /= 0 and not s1_hud then
                rr := '1' & rr(7 downto 1); gg := '1' & gg(7 downto 1); bb := '1' & bb(7 downto 1);
            end if;

            for k in 0 to NC - 1 loop
                if s1_chit(k) = '1' and c_c_b(k)(4 - s1_cidx(k)) = '1' then
                    rr := x"FF"; gg := x"D8"; bb := x"40";
                end if;
            end loop;
            for k in 0 to NE - 1 loop
                if s1_ehit(k) = '1' and c_e_b(k)(11 - s1_eidx(k)) = '1' then
                    if c_e_kd(k) = '1' then rr := x"FF"; gg := x"40"; bb := x"48";
                    else rr := x"50"; gg := x"E8"; bb := x"60"; end if;
                end if;
            end loop;
            if s1_bul then rr := x"FF"; gg := x"A0"; bb := x"30"; end if;
            if s1_shit and c_s_b(23 - s1_sidx) = '1' then rr := x"E0"; gg := x"E8"; bb := x"FF"; end if;
            if s1_beam then rr := x"B0"; gg := x"FF"; bb := x"FF"; end if;
            if s1_xpl then
                pc := XPAL((to_integer(fcnt(2 downto 1)) + s1_xk) mod 4);
                rr := pc(23 downto 16); gg := pc(15 downto 8); bb := pc(7 downto 0);
            end if;

            -- Anzeige
            if s1_hud then
                rr := x"0A"; gg := x"08"; bb := x"1C";
                if s1_scan_bg then rr := x"10"; gg := x"0C"; bb := x"2C"; end if;
                if s1_win then rr := x"90"; gg := x"90"; bb := x"B0"; end if;
                if s1_mmc then rr := x"FF"; gg := x"D8"; bb := x"40"; end if;
                if s1_mme then rr := x"50"; gg := x"E8"; bb := x"60"; end if;
                if s1_mmj then rr := x"FF"; gg := x"40"; bb := x"48"; end if;
                if s1_mms then rr := x"FF"; gg := x"FF"; bb := x"FF"; end if;
                if s1_scan_fr then rr := x"60"; gg := x"48"; bb := x"A0"; end if;
                if s1_score then
                rr := x"E0"; gg := x"E0"; bb := x"F0";
                if cheated = '1' then gg := x"90"; bb := x"30"; end if; -- zaehlt nicht
            end if;
                if s1_life then rr := x"E0"; gg := x"E8"; bb := x"FF"; end if;
                if s1_bomb then rr := x"FF"; gg := x"A0"; bb := x"30"; end if;
                if s1_wave then rr := x"F0"; gg := x"C0"; bb := x"40"; end if;
                if s1_hudline then rr := x"60"; gg := x"48"; bb := x"A0"; end if;
            end if;

            if s1_tbox then
                rr := "00" & rr(7 downto 2); gg := "00" & gg(7 downto 2); bb := "00" & bb(7 downto 2);
            end if;
            if s1_txt then rr := s1_col(23 downto 16); gg := s1_col(15 downto 8); bb := s1_col(7 downto 0); end if;
            if not s1_de then rr := x"00"; gg := x"00"; bb := x"00"; end if;

            if HDMI_FORMAT then
                V_R <= "00" & rr; V_G <= "00" & gg;
                if s1_de then V_B <= "10" & bb; else V_B <= "00" & bb; end if;
            else
                V_R <= rr & "00"; V_G <= gg & "00"; V_B <= bb & "00";
            end if;
            V_HSYNC <= s1_hs;
            V_VSYNC <= s1_vs;
        end if;
    end process;

end architecture rtl;
