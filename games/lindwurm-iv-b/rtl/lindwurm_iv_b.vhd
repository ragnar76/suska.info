------------------------------------------------------------------------
-- Lindwurm - Schiessspiel fuer die Suska-IV-B (IV-BH, HDMI)
--
-- Eigenstaendiger Core ohne Suska-IP, Bild 640x480 @ 60 Hz.
-- In einer Hoehle voller Kristalle windet sich ein Lindwurm aus Gliedern
-- von oben nach unten. Stoesst er an den Rand oder an einen Kristall,
-- rutscht er eine Reihe tiefer und kehrt um. Unten wehrt sich der
-- Spieler mit seiner Kristallkanone. Jedes getroffene Glied wird zu einem
-- Kristall, der Wurm zerfaellt dort in zwei Teile, das Glied dahinter
-- wird zum neuen Kopf. Unten im Spielerbereich kehrt der Wurm um und
-- wandert dort weiter, von der Seite kommen dann einzelne Koepfe dazu.
-- Eine Fledermaus flattert im Zickzack durch den Spielerbereich und
-- frisst Kristalle.
--
-- Punkte: Kopf 100, Glied 10, Kristall zerstoert 1, Fledermaus 300/600/900
-- (je naeher am Spieler, desto mehr). Nach einem verlorenen Leben werden
-- angeschlagene Kristalle repariert (je 5 Punkte). 3 Leben, alle 12000
-- Punkte ein weiteres.
--
-- Ablauf wie Himmelswacht: Titelbild mit "PRESS BUTTON TO PLAY", Feuer
-- startet. Kommt IDLE_SEC Sekunden keine Eingabe (im Spiel viermal so
-- lange), spielt der Computer vor. Feuer startet dann ein Spiel, jede
-- andere Eingabe fuehrt zum Titelbild. Nach "GAME OVER" ist Feuer 3 s
-- gesperrt.
--
-- Steuerung (ueber den AVR, IKBD-Protokoll), alles gleichzeitig nutzbar:
--   Maus            : Kanone, linke Taste feuert
--   Tastatur        : Cursortasten, Leertaste feuert
--   Joystick 1      : Kanone, Feuer
--   Driving Control.: an Joystick 1, Drehen bewegt die Kanone waagerecht
-- Feuer gehalten schiesst laufend (immer nur ein Schuss unterwegs).
-- Die Maus ist eingeschaltet; Joystick 0 teilt sich beim Atari den
-- Anschluss mit ihr und wird deshalb nicht gemeldet.
--
-- Schalter (CONFIG, '1' = oben): CONFIG(10): Ton an/aus.
-- LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller
--       erkannt, LED4 PLL nicht eingerastet.
--
-- Darstellung ohne Bildspeicher: Die Kristalle liegen in einem kleinen
-- RAM (eine Zelle 16x16 Pixel, 2 Bit: 0 leer, 1..3 Treffer bis zum
-- Zerfall), in zwei Kopien: eine fuer das Spiel, eine fuer den Bildaufbau.
-- Waehrend jeder Zeile wird fuer die naechste festgehalten, welche Glieder
-- sie schneiden. Der Bildaufbau laeuft in drei Registerstufen.
------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity LINDWURM_IV_B is
    generic(
        HDMI_FORMAT      : boolean := true; -- IV-BH; false = IV-BV (VGA-DAC)
        INIT_WAIT_FRAMES : integer range 1 to 63 := 30;
        IDLE_SEC         : integer range 1 to 60 := 15; -- ohne Eingabe so lange bis zur Vorfuehrung
        START_LIVES      : integer range 1 to 7 := 3;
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
end entity LINDWURM_IV_B;

architecture rtl of LINDWURM_IV_B is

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

    -- Spielfeld: 40 x 30 Zellen zu 16 x 16 Pixeln, Zeile 0 ist die Anzeige
    constant ZONE_Y  : integer := 384;   -- Spielerbereich: Zeilen 24..29
    constant ZONE_ROW: integer := 24;
    constant PY_MAX  : integer := 464;
    constant PX_MAX  : integer := 624;
    constant NS      : integer := 16;    -- Wurmglieder gleichzeitig
    constant LIVES0  : integer := START_LIVES;
    constant DIE_FR  : integer := 100;   -- Dauer der Explosion
    constant MSG_FR  : integer := 90;    -- GET READY / WAVE CLEARED

    -- Kleine Bilder: '.' durchsichtig, a/b/c drei Farben
    type pic_t is array (0 to 15) of string(1 to 16);
    constant BODY_P : pic_t := (
        "................",
        ".....aaaaaa.....",
        "...aaaaaaaaaa...",
        "..aaaccaaaaaaa..",
        "..aacccaaaaaaa..",
        ".aaaccaaaaaaaaa.",
        ".aaaaaaaaaaaaaa.",
        ".bbbbbbbbbbbbbb.",
        ".aaaaaaaaaaaaaa.",
        ".aaaaaaaaaaaaaa.",
        ".bbbbbbbbbbbbbb.",
        "..aaaaaaaaaaaa..",
        "..aaaaaaaaaaaa..",
        "...aaaaaaaaaa...",
        ".b...aaaaaa...b.",
        "b..............b");
    constant HEAD_P : pic_t := (
        "..b..........b..",
        "...b........b...",
        "....aaaaaaaa....",
        "..aaaaaaaaaaaa..",
        ".aaccaaaaaaccaa.",
        ".aacbaaaaaacbaa.",
        ".aaaaaaaaaaaaaa.",
        ".aaaaaaaaaaaaaa.",
        ".aaaaaaaaaaaaaa.",
        ".aaabbbbbbbbaaa.",
        ".aaaacaaaacaaaa.",
        "..aaaaaaaaaaaa..",
        "..aaaaaaaaaaaa..",
        "...aaaaaaaaaa...",
        ".b...aaaaaa...b.",
        "b..............b");
    constant PLAYER_P : pic_t := (
        "................",
        ".......cc.......",
        ".......cc.......",
        "......aaaa......",
        "......aaaa......",
        ".....aaaaaa.....",
        ".....abbbba.....",
        "....aaaaaaaa....",
        "...aaaaaaaaaa...",
        "..aaaabbbbaaaa..",
        ".aaaaaaaaaaaaaa.",
        ".aabbaaaaaabbaa.",
        ".aaaaaaaaaaaaaa.",
        "..bb........bb..",
        "..bb........bb..",
        "................");
    constant BAT_A : pic_t := (
        "................",
        "a..............a",
        "aa............aa",
        "aaa..........aaa",
        "aaaa...bb...aaaa",
        "aaaaa.bbbb.aaaaa",
        ".aaaaabccbaaaaa.",
        "..aaaabbbbaaaa..",
        "...aaabbbbaaa...",
        "....a.bbbb.a....",
        ".......bb.......",
        "......b..b......",
        "................",
        "................",
        "................",
        "................");
    constant BAT_B : pic_t := (
        "................",
        "................",
        "................",
        "................",
        ".......bb.......",
        "......bbbb......",
        "...aaabccbaaa...",
        "..aaaabbbbaaaa..",
        ".aaaaabbbbaaaaa.",
        "aaaaa.bbbb.aaaaa",
        "aaaa...bb...aaaa",
        "aaa..........aaa",
        "aa....b..b....aa",
        "a..............a",
        "................",
        "................");
    type rom_t is array (0 to 255) of integer range 0 to 3;
    function to_rom(p : pic_t) return rom_t is
        variable r : rom_t;
    begin
        for y in 0 to 15 loop
            for x in 0 to 15 loop
                case p(y)(x + 1) is
                    when 'a' => r(y * 16 + x) := 1;
                    when 'b' => r(y * 16 + x) := 2;
                    when 'c' => r(y * 16 + x) := 3;
                    when others => r(y * 16 + x) := 0;
                end case;
            end loop;
        end loop;
        return r;
    end function;
    constant BODY_R   : rom_t := to_rom(BODY_P);
    constant HEAD_R   : rom_t := to_rom(HEAD_P);
    constant PLAYER_R : rom_t := to_rom(PLAYER_P);
    constant BATA_R   : rom_t := to_rom(BAT_A);
    constant BATB_R   : rom_t := to_rom(BAT_B);

    -- Kristallfarben je Welle: Hauptfarbe, Schatten, Glanz
    type rgb_t is array (0 to 7) of std_logic_vector(23 downto 0);
    constant CRY_A : rgb_t := (x"30D0C8", x"A060F0", x"F04060", x"40E070", x"F0B030", x"4080FF", x"FF70C0", x"C0E8FF");
    constant CRY_B : rgb_t := (x"1A7A80", x"5A2C90", x"902038", x"1E8040", x"906010", x"2040A0", x"A03070", x"6088A8");
    constant CRY_C : rgb_t := (x"C0FFF8", x"E8C8FF", x"FFC0D0", x"C8FFD8", x"FFE8B0", x"C0D8FF", x"FFD0F0", x"FFFFFF");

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
    signal m_strobe  : std_logic;
    signal m_dx, m_dy : integer range -128 to 127;
    signal m_btn     : std_logic_vector(1 downto 0);
    signal j_up, j_down, j_left, j_right, j_fire : std_logic;
    signal drv_delta : integer range -32 to 32;
    signal drv_det   : std_logic_vector(0 to 1);
    signal macc_x, macc_y : integer range -2048 to 2047 := 0;
    signal fire_old  : std_logic := '0';
    signal fire_hold : std_logic := '0';

    -- Kristall-RAM: Adresse = Zeile * 64 + Spalte, zwei Kopien
    type cram_t is array (0 to 2047) of std_logic_vector(1 downto 0);
    signal ram_g, ram_r : cram_t := (others => "00");
    signal g_addr    : integer range 0 to 2047 := 0;
    signal g_we      : std_logic := '0';
    signal g_wd      : std_logic_vector(1 downto 0) := "00";
    signal g_q       : std_logic_vector(1 downto 0);
    signal r_addr    : integer range 0 to 2047 := 0;
    signal r_q       : std_logic_vector(1 downto 0);

    -- Spieler und Schuss
    signal px        : integer range 0 to PX_MAX := 312;
    signal py        : integer range ZONE_Y to PY_MAX := PY_MAX;
    signal blt_on    : std_logic := '0';
    signal blt_x     : integer range 0 to 639 := 0;
    signal blt_y     : integer range -32 to 511 := 0;

    -- Wurmglieder
    type sx_t is array (0 to NS - 1) of integer range 0 to 639;
    type sy_t is array (0 to NS - 1) of integer range 0 to 511;
    type vr_t is array (0 to NS - 1) of integer range 0 to 15;
    signal s_on      : std_logic_vector(0 to NS - 1) := (others => '0');
    signal s_head    : std_logic_vector(0 to NS - 1) := (others => '0');
    signal s_dir     : std_logic_vector(0 to NS - 1) := (others => '0'); -- '0' rechts, '1' links
    signal s_up      : std_logic_vector(0 to NS - 1) := (others => '0'); -- '0' runter, '1' rauf
    signal s_x       : sx_t := (others => 0);
    signal s_y       : sy_t := (others => 0);
    signal s_vr      : vr_t := (others => 0);
    signal spd       : integer range 1 to 8 := 2;

    -- Fledermaus
    signal bat_on    : std_logic := '0';
    signal bat_x     : integer range 0 to 639 := 0;
    signal bat_y     : integer range ZONE_Y to PY_MAX := ZONE_Y;
    signal bat_left  : std_logic := '0';
    signal bat_up    : std_logic := '0';
    signal bat_tmr   : integer range 0 to 1023 := 400;
    signal head_tmr  : integer range 0 to 511 := 180;

    -- Spielstand
    signal lives     : integer range 0 to 7 := LIVES0;
    signal wave      : integer range 1 to 99 := 1;
    signal score     : integer range 0 to 999999 := 0;
    signal next_life : integer range 0 to 1048575 := 12000;
    type bcd6_t is array (0 to 5) of integer range 0 to 9;
    signal score_bcd : bcd6_t := (others => 0);
    signal over      : std_logic := '1';  -- kein Spiel aktiv (Titel oder Spielende)
    signal die_tmr   : integer range 0 to 127 := 0;
    signal ready_tmr : integer range 0 to 127 := 0;
    signal clear_tmr : integer range 0 to 127 := 0;
    signal init_req  : std_logic := '1';  -- Kristallfeld neu anlegen
    signal worm_req  : std_logic := '0';  -- danach Wurm setzen
    signal worm_len  : integer range 0 to NS := 0;
    signal lfsr      : std_logic_vector(31 downto 0) := x"1D872B41";

    -- Betriebsart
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
    signal s1_col, s2_col : std_logic_vector(23 downto 0) := (others => '1');
    constant LIVES_C : integer := 7;      -- mit Cheat
    signal over_tab  : std_logic := '0';  -- nach GAME OVER: Bestenliste zeigen
    signal auto_tx   : integer range 0 to PX_MAX := 312;
    signal auto_tmr  : integer range 0 to 15 := 0;
    signal a_by      : integer range 0 to 511 := 0;
    signal a_bx      : integer range 0 to 639 := 0;
    signal a_found   : std_logic := '0';

    signal snd_start : std_logic := '0';
    signal snd_id    : integer range 0 to 15 := 0;
    signal hb        : std_logic := '0';
    signal act_cnt   : integer range 0 to 7 := 0;

    -- Spiel-Engine
    type eng_t is (E_IDLE, E_INPUT, E_BOLT, E_SEG, E_BAT, E_COLL, E_SPAWN, E_AUTO, E_AUTO2, E_WAVE,
                   E_REPAIR, E_INIT, E_BCD, E_DONE);
    signal eng       : eng_t := E_IDLE;
    signal idx       : integer range 0 to NS - 1 := 0;
    signal sub       : integer range 0 to 3 := 0;
    signal bstep     : integer range 0 to 3 := 0;
    signal hit_seg   : integer range 0 to NS := NS;   -- NS = kein Treffer
    signal hit_bat   : std_logic := '0';
    signal blocked   : std_logic := '0';
    signal ini_a     : integer range 0 to 2047 := 0;
    signal bcd_sh    : unsigned(43 downto 0) := (others => '0');
    signal bcd_cnt   : integer range 0 to 20 := 0;

    -- Zeilenvorbereitung: welche Glieder, Spieler und Fledermaus die naechste Zeile schneiden
    type ly_t is array (0 to NS - 1) of unsigned(3 downto 0);
    signal nxt_on, cur_on : std_logic_vector(0 to NS - 1) := (others => '0');
    signal nxt_ly, cur_ly : ly_t := (others => (others => '0'));
    signal nxt_x, cur_x   : sx_t := (others => 0);
    signal nxt_hd, cur_hd : std_logic_vector(0 to NS - 1) := (others => '0');
    signal p_y       : integer range 0 to 1023 := 0;

    -- Bildaufbau, Stufe 1
    type lx_t is array (0 to NS - 1) of unsigned(3 downto 0);
    signal s1_hit    : std_logic_vector(0 to NS - 1) := (others => '0');
    signal s1_lx     : lx_t := (others => (others => '0'));
    signal s1_cry    : std_logic_vector(1 downto 0) := "00";
    signal s1_cx, s1_cy : unsigned(3 downto 0) := (others => '0');
    signal s1_pl, s1_bat, s1_blt, s1_exp, s1_hud, s1_dig, s1_life, s1_txt, s1_tbox, s1_de, s1_star : boolean := false;
    signal s1_plx, s1_ply, s1_btx, s1_bty : unsigned(3 downto 0) := (others => '0');
    signal s1_bg_r, s1_bg_b : unsigned(7 downto 0) := (others => '0');
    signal s1_hs, s1_vs : std_logic := '1';
    -- Stufe 2
    signal s2_seg    : integer range 0 to 3 := 0;
    signal s2_shead  : boolean := false;
    signal s2_cry    : integer range 0 to 3 := 0;
    signal s2_pl, s2_bat : integer range 0 to 3 := 0;
    signal s2_blt, s2_exp, s2_hud, s2_dig, s2_life, s2_txt, s2_tbox, s2_de, s2_star : boolean := false;
    signal s2_bg_r, s2_bg_b : unsigned(7 downto 0) := (others => '0');
    signal s2_hs, s2_vs : std_logic := '1';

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

    -- RAM-Adresse einer Zelle
    function cell(row, col : integer) return integer is
    begin
        return (row mod 32) * 64 + (col mod 64);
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
        generic map(INIT_WAIT_FRAMES => INIT_WAIT_FRAMES, MOUSE => true)
        port map(
            clk => clk, rst => rst, frame_tick => frame_tick,
            rxd => KEYB_RxD, txd => KEYB_TxD,
            keys => keys, joy0 => joy0, joy1 => joy1,
            mouse_strobe => m_strobe, mouse_dx => m_dx, mouse_dy => m_dy, mouse_btn => m_btn,
            rx_strobe => rx_strobe, rx_byte => open);

    I_DRIVE: entity work.DRIVE_INPUT
        port map(
            clk => clk, rst => rst, frame_tick => frame_tick, joy0 => joy0, joy1 => joy1,
            up => j_up, down => j_down, left => j_left, right => j_right, fire => j_fire,
            delta => drv_delta, det => drv_det);

    I_SOUND: entity work.WORM_SOUND
        port map(
            clk => clk, rst => rst, enable => cfg_s2(10), frame_tick => frame_tick,
            snd_start => snd_start, snd_id => snd_id,
            DAC_SCLK => DAC_SCLK, DAC_SDATA => DAC_SDATA, DAC_SYNCn => DAC_SYNCn, DAC_LDACn => DAC_LDACn);

    ------------------------------------------------------------------
    -- Kristall-RAM: Kopie fuer das Spiel (lesen/schreiben) und Kopie
    -- fuer den Bildaufbau (schreiben vom Spiel, lesen vom Bild)
    ------------------------------------------------------------------
    P_RAM_G: process(clk)
    begin
        if rising_edge(clk) then
            if g_we = '1' then ram_g(g_addr) <= g_wd; end if;
            g_q <= ram_g(g_addr);
        end if;
    end process;

    P_RAM_R: process(clk)
    begin
        if rising_edge(clk) then
            if g_we = '1' then ram_r(g_addr) <= g_wd; end if;
            r_q <= ram_r(r_addr);
        end if;
    end process;

    -- Lesen fuer das Bild einen Pixel voraus: r_q gehoert dann zu hcnt
    r_addr <= cell(vcnt / 16, (hcnt + 1) / 16);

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
    -- Spiel-Engine
    ------------------------------------------------------------------
    P_GAME: process(clk)
        variable mx, my, qx, qy, v, w, n, best, bd : integer;
        variable fire, user, fire_edge : std_logic;
        variable snd_on : boolean;
        variable s_id   : integer range 0 to 15;
        variable active : boolean;
        variable sh     : unsigned(43 downto 0);
        variable rnd    : std_logic_vector(7 downto 0);
        variable hs     : integer range 0 to NS;

        procedure sound(id : integer) is
        begin
            if not snd_on or id > s_id then snd_on := true; s_id := id; end if;
        end procedure;

        procedure add_score(p : integer) is
        begin
            score <= clamp(score + p, 0, 999999);
        end procedure;

        -- Wurm mit n Gliedern oben in der Mitte, Kopf rechts, nach rechts laufend
        procedure spawn_worm(cnt : integer) is
        begin
            for i in 0 to NS - 1 loop
                if i < cnt then
                    s_on(i) <= '1';
                    s_x(i) <= 16 * (9 + cnt - i);
                    s_y(i) <= 16;
                else
                    s_on(i) <= '0';
                end if;
                if i = 0 then s_head(i) <= '1'; else s_head(i) <= '0'; end if;
                s_dir(i) <= '0'; s_up(i) <= '0'; s_vr(i) <= 0;
            end loop;
        end procedure;

        -- neues Spiel (ov = '0') oder Titelbild (ov = '1')
        procedure new_game(ov : std_logic) is
        begin
            s_on <= (others => '0'); blt_on <= '0'; bat_on <= '0';
            lives <= LIVES0; wave <= 1; score <= 0; next_life <= 12000;
            die_tmr <= 0; ready_tmr <= 0; clear_tmr <= 0;
            bat_tmr <= 400; head_tmr <= 180; spd <= 2;
            over <= ov; init_req <= '1'; worm_req <= not ov; worm_len <= 10;
            px <= 312; py <= PY_MAX;
            cheated <= '0'; skip_req <= '0';
        end procedure;

        -- nach new_game: Spiel mit Cheat, wenn der Code eingegeben wurde
        procedure cheat_start is
        begin
            if sec_armed = '1' then
                lives <= LIVES_C; cheated <= '1';
            end if;
        end procedure;
    begin
        if rising_edge(clk) then
            -- Galois-LFSR, 32 Bit
            if lfsr(0) = '1' then
                lfsr <= ('0' & lfsr(31 downto 1)) xor x"80200003";
            else
                lfsr <= '0' & lfsr(31 downto 1);
            end if;
            -- Zufallsbyte aus weit auseinanderliegenden Bits
            rnd := lfsr(31) & lfsr(27) & lfsr(23) & lfsr(19) & lfsr(15) & lfsr(11) & lfsr(7) & lfsr(3);

            if rx_strobe = '1' then act_cnt <= 7; end if;
            snd_start <= '0';
            hs_check <= '0'; hs_inv <= '0';
            g_we <= '0';
            snd_on := false; s_id := 0;

            armed_old <= sec_armed;
            if sec_armed = '1' and armed_old = '0' then sound(14); end if;
            if hs_egg = '1' then sound(10); end if;
            if sec_skip = '1' then skip_req <= '1'; end if;
            active := over = '0' and die_tmr = 0 and ready_tmr = 0 and clear_tmr = 0;

            -- Mausbewegung sammeln
            if m_strobe = '1' then
                macc_x <= clamp(macc_x + m_dx, -2048, 2047);
                macc_y <= clamp(macc_y + m_dy, -2048, 2047);
            end if;

            if rst = '1' then
                new_game('1');
                mode <= M_TITLE; idle_cnt <= 0; over_tmr <= 0; over_tab <= '0'; hs_inv_old <= '0';
                eng <= E_IDLE; fire_old <= '0'; fire_hold <= '0';
                macc_x <= 0; macc_y <= 0;
            else
                case eng is
                    when E_IDLE =>
                        if frame_tick = '1' then
                            fcnt <= fcnt + 1;
                            if fcnt(4 downto 0) = 0 then hb <= not hb; end if;
                            if act_cnt /= 0 and rx_strobe = '0' then act_cnt <= act_cnt - 1; end if;
                            eng <= E_INPUT;
                        end if;

                    when E_INPUT =>
                        mx := macc_x; my := macc_y;
                        if m_strobe = '1' then
                            macc_x <= m_dx; macc_y <= m_dy;
                        else
                            macc_x <= 0; macc_y <= 0;
                        end if;
                        qx := px + mx - drv_delta * 8;
                        qy := py + my;
                        if keys(16#4B#) = '1' or j_left = '1'  then qx := qx - 4; end if;
                        if keys(16#4D#) = '1' or j_right = '1' then qx := qx + 4; end if;
                        if keys(16#48#) = '1' or j_up = '1'    then qy := qy - 4; end if;
                        if keys(16#50#) = '1' or j_down = '1'  then qy := qy + 4; end if;
                        fire := keys(16#39#) or j_fire or m_btn(1);
                        fire_old <= fire;
                        fire_edge := fire and not fire_old;

                        user := '0';
                        if keys /= (keys'range => '0') or j_up = '1' or j_down = '1' or j_left = '1' or
                           j_right = '1' or j_fire = '1' or drv_delta /= 0 or mx /= 0 or my /= 0 or m_btn /= "00" then
                            user := '1';
                        end if;
                        if user = '1' then idle_cnt <= 0;
                        elsif idle_cnt < 4 * IDLE_FR then idle_cnt <= idle_cnt + 1;
                        end if;

                        -- Vorfuehrung: unter das tiefste Glied fahren und dauernd schiessen,
                        -- Ziel nur alle 12 Bilder neu und mit Zufallsfehler
                        -- (das Ziel sucht E_AUTO, ein Glied pro Takt)
                        if mode = M_DEMO then
                            if auto_tmr = 0 then auto_tmr <= 11; else auto_tmr <= auto_tmr - 1; end if;
                            qx := px; qy := PY_MAX;
                            if px < auto_tx - 3 then qx := px + 4; elsif px > auto_tx + 3 then qx := px - 4; end if;
                            fire := '1';
                        end if;

                        if die_tmr = 0 then
                            px <= clamp(qx, 0, PX_MAX);
                            py <= clamp(qy, ZONE_Y, PY_MAX);
                        end if;

                        fire_hold <= '0';
                        hs_inv_old <= hs_entry;
                        case mode is
                            when M_TITLE =>
                                if fire_edge = '1' then
                                    new_game('0'); mode <= M_PLAY; cheat_start;
                                elsif idle_cnt >= IDLE_FR then
                                    new_game('0'); mode <= M_DEMO;
                                end if;
                            when M_PLAY =>
                                fire_hold <= fire;
                                if idle_cnt >= 4 * IDLE_FR then
                                    new_game('0'); mode <= M_DEMO;
                                end if;
                            when M_DEMO =>
                                if fire_edge = '1' then
                                    new_game('0'); mode <= M_PLAY; cheat_start;
                                elsif user = '1' then
                                    new_game('1'); mode <= M_TITLE;
                                else
                                    fire_hold <= '1';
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
                                    new_game('0'); mode <= M_PLAY; cheat_start;
                                elsif idle_cnt >= IDLE_FR then
                                    new_game('0'); mode <= M_DEMO;
                                end if;
                        end case;
                        eng <= E_BOLT; bstep <= 0; sub <= 0;

                    when E_BOLT =>
                        -- Schuss in 4 Schritten zu 4 Pixeln, jeder Schritt prueft Kristall,
                        -- Glieder und Fledermaus
                        if sub = 0 then
                            if blt_on = '0' then
                                if fire_hold = '1' and active then
                                    blt_on <= '1'; blt_x <= px + 7; blt_y <= py - 8;
                                    sound(0);
                                end if;
                                eng <= E_SEG; idx <= 0; sub <= 0;
                            else
                                v := blt_y - 4;
                                if v < 16 then
                                    blt_on <= '0';
                                    eng <= E_SEG; idx <= 0; sub <= 0;
                                else
                                    blt_y <= v;
                                    g_addr <= cell(v / 16, blt_x / 16);
                                    hs := NS;
                                    for i in NS - 1 downto 0 loop
                                        if s_on(i) = '1' and blt_x >= s_x(i) and blt_x <= s_x(i) + 15 and
                                           v <= s_y(i) + 15 and v + 7 >= s_y(i) then
                                            hs := i;
                                        end if;
                                    end loop;
                                    hit_seg <= hs;
                                    if bat_on = '1' and blt_x >= bat_x and blt_x <= bat_x + 15 and
                                       v <= bat_y + 15 and v + 7 >= bat_y then
                                        hit_bat <= '1';
                                    else
                                        hit_bat <= '0';
                                    end if;
                                    sub <= 1;
                                end if;
                            end if;
                        elsif sub = 1 then
                            sub <= 2; -- RAM liest
                        else
                            sub <= 0;
                            if hit_seg /= NS then
                                -- Glied getroffen: wird zum Kristall, Wurm zerfaellt
                                blt_on <= '0';
                                s_on(hit_seg) <= '0';
                                if hit_seg < NS - 1 then s_head(hit_seg + 1) <= '1'; end if;
                                if s_head(hit_seg) = '1' then add_score(100); sound(3); else add_score(10); sound(2); end if;
                                g_addr <= cell((s_y(hit_seg) + 8) / 16, (s_x(hit_seg) + 8) / 16);
                                g_we <= '1'; g_wd <= "11";
                                eng <= E_SEG; idx <= 0;
                            elsif hit_bat = '1' then
                                blt_on <= '0'; bat_on <= '0';
                                v := abs (bat_y - py);
                                if v < 24 then add_score(900); elsif v < 56 then add_score(600); else add_score(300); end if;
                                sound(4);
                                eng <= E_SEG; idx <= 0;
                            elsif g_q /= "00" then
                                -- Kristall angeschlagen
                                blt_on <= '0';
                                g_we <= '1'; g_wd <= std_logic_vector(unsigned(g_q) - 1);
                                if g_q = "01" then add_score(1); end if;
                                sound(1);
                                eng <= E_SEG; idx <= 0;
                            elsif bstep = 3 then
                                eng <= E_SEG; idx <= 0;
                            else
                                bstep <= bstep + 1;
                            end if;
                        end if;

                    when E_SEG =>
                        -- Glieder bewegen; an Zellgrenzen die naechste Zelle pruefen
                        if not active then
                            eng <= E_BAT; sub <= 0;
                        elsif sub = 0 then
                            if s_on(idx) = '0' then
                                if idx = NS - 1 then eng <= E_BAT; else idx <= idx + 1; end if;
                            elsif s_vr(idx) /= 0 then
                                -- senkrechter Schritt laeuft
                                if s_up(idx) = '1' then s_y(idx) <= s_y(idx) - spd; else s_y(idx) <= s_y(idx) + spd; end if;
                                s_vr(idx) <= s_vr(idx) - spd;
                                if idx = NS - 1 then eng <= E_BAT; else idx <= idx + 1; end if;
                            elsif s_x(idx) mod 16 = 0 then
                                -- an einer Zellgrenze: ist die naechste Zelle frei?
                                if s_dir(idx) = '0' then v := s_x(idx) / 16 + 1; else v := s_x(idx) / 16 - 1; end if;
                                if v < 0 or v > 39 then blocked <= '1'; else blocked <= '0'; end if;
                                g_addr <= cell(s_y(idx) / 16, v);
                                sub <= 1;
                            else
                                if s_dir(idx) = '0' then s_x(idx) <= s_x(idx) + spd; else s_x(idx) <= s_x(idx) - spd; end if;
                                if idx = NS - 1 then eng <= E_BAT; else idx <= idx + 1; end if;
                            end if;
                        elsif sub = 1 then
                            sub <= 2;
                        else
                            sub <= 0;
                            if blocked = '1' or g_q /= "00" then
                                -- eine Reihe tiefer (unten im Spielerbereich wieder hoch), umkehren
                                w := s_y(idx) / 16;
                                if s_up(idx) = '0' and w >= 29 then
                                    s_up(idx) <= '1'; s_y(idx) <= s_y(idx) - spd;
                                elsif s_up(idx) = '1' and w <= ZONE_ROW then
                                    s_up(idx) <= '0'; s_y(idx) <= s_y(idx) + spd;
                                elsif s_up(idx) = '1' then
                                    s_y(idx) <= s_y(idx) - spd;
                                else
                                    s_y(idx) <= s_y(idx) + spd;
                                end if;
                                s_vr(idx) <= 16 - spd;
                                s_dir(idx) <= not s_dir(idx);
                            else
                                if s_dir(idx) = '0' then s_x(idx) <= s_x(idx) + spd; else s_x(idx) <= s_x(idx) - spd; end if;
                            end if;
                            if idx = NS - 1 then eng <= E_BAT; else idx <= idx + 1; end if;
                        end if;

                    when E_BAT =>
                        eng <= E_COLL;
                        if active then
                            if bat_on = '1' then
                                -- Zickzack, frisst den Kristall unter ihrer Mitte
                                v := bat_y;
                                if bat_up = '1' then v := v - 3; else v := v + 3; end if;
                                if v <= ZONE_Y then v := ZONE_Y; bat_up <= '0'; end if;
                                if v >= PY_MAX then v := PY_MAX; bat_up <= '1'; end if;
                                bat_y <= v;
                                if bat_left = '1' then w := bat_x - 2; else w := bat_x + 2; end if;
                                if w < 0 or w > PX_MAX then
                                    bat_on <= '0';
                                else
                                    bat_x <= w;
                                    g_addr <= cell((v + 8) / 16, (w + 8) / 16);
                                    g_we <= '1'; g_wd <= "00";
                                end if;
                            elsif bat_tmr = 0 then
                                bat_on <= '1';
                                bat_tmr <= 300 + to_integer(unsigned(rnd));
                                bat_left <= rnd(0);
                                if rnd(0) = '1' then bat_x <= PX_MAX; else bat_x <= 0; end if;
                                bat_y <= ZONE_Y + to_integer(unsigned(rnd(6 downto 1)));
                                bat_up <= rnd(7);
                            else
                                bat_tmr <= bat_tmr - 1;
                            end if;
                        end if;

                    when E_COLL =>
                        eng <= E_SPAWN;
                        if active then
                            for i in 0 to NS - 1 loop
                                if s_on(i) = '1' and s_x(i) + 13 >= px + 2 and s_x(i) + 2 <= px + 13 and
                                   s_y(i) + 13 >= py + 2 and s_y(i) + 2 <= py + 13 then
                                    die_tmr <= DIE_FR; blt_on <= '0'; sound(5);
                                end if;
                            end loop;
                            if bat_on = '1' and bat_x + 13 >= px + 2 and bat_x + 2 <= px + 13 and
                               bat_y + 12 >= py + 2 and bat_y + 3 <= py + 13 then
                                die_tmr <= DIE_FR; blt_on <= '0'; sound(5);
                            end if;
                        end if;

                    when E_SPAWN =>
                        -- ist der Wurm unten angekommen, kommen von der Seite einzelne Koepfe
                        eng <= E_AUTO; idx <= 0; a_by <= 0; a_found <= '0';
                        if active then
                            n := 0;
                            for i in 0 to NS - 1 loop
                                if s_on(i) = '1' and s_y(i) >= ZONE_Y then n := 1; end if;
                            end loop;
                            if n = 1 then
                                if head_tmr /= 0 then
                                    head_tmr <= head_tmr - 1;
                                else
                                    head_tmr <= 150 + to_integer(unsigned(rnd(6 downto 0)));
                                    hs := NS;
                                    for i in NS - 1 downto 0 loop
                                        if s_on(i) = '0' then hs := i; end if;
                                    end loop;
                                    if hs /= NS then
                                        s_on(hs) <= '1'; s_head(hs) <= '1'; s_up(hs) <= '0'; s_vr(hs) <= 0;
                                        s_y(hs) <= ZONE_Y;
                                        if rnd(1) = '1' then
                                            s_x(hs) <= 0; s_dir(hs) <= '0';
                                        else
                                            s_x(hs) <= PX_MAX; s_dir(hs) <= '1';
                                        end if;
                                        -- das Glied dahinter wird ebenfalls Kopf
                                        if hs < NS - 1 then s_head(hs + 1) <= '1'; end if;
                                    end if;
                                end if;
                            end if;
                        end if;

                    when E_AUTO =>
                        -- Vorfuehrung: tiefstes Glied suchen, ein Glied pro Takt
                        if s_on(idx) = '1' and s_y(idx) >= a_by then
                            a_by <= s_y(idx); a_bx <= s_x(idx); a_found <= '1';
                        end if;
                        if idx = NS - 1 then eng <= E_AUTO2; else idx <= idx + 1; end if;

                    when E_AUTO2 =>
                        -- neues Ziel nur alle 12 Bilder, mit Zufallsfehler
                        if mode = M_DEMO and auto_tmr = 0 and a_found = '1' then
                            auto_tx <= clamp(a_bx + to_integer(unsigned(rnd(5 downto 0))) - 32, 0, PX_MAX);
                        end if;
                        eng <= E_WAVE;

                    when E_WAVE =>
                        eng <= E_BCD;
                        -- Extraleben
                        if over = '0' and score >= next_life then
                            next_life <= next_life + 12000;
                            if lives < 7 then lives <= lives + 1; end if;
                            sound(8);
                        end if;
                        if ready_tmr /= 0 then ready_tmr <= ready_tmr - 1; end if;
                        if over = '0' and die_tmr /= 0 then
                            die_tmr <= die_tmr - 1;
                            if die_tmr = 1 then
                                n := 0;
                                for i in 0 to NS - 1 loop
                                    if s_on(i) = '1' then n := n + 1; end if;
                                end loop;
                                worm_len <= n;
                                bat_on <= '0'; blt_on <= '0';
                                if lives <= 1 then
                                    lives <= 0;
                                    over <= '1'; sound(7);
                                    if mode = M_DEMO then
                                        new_game('1'); mode <= M_TITLE; idle_cnt <= 0;
                                    else
                                        mode <= M_OVER; over_tmr <= 180; over_tab <= '0';
                                    end if;
                                else
                                    lives <= lives - 1;
                                    -- Kristalle reparieren, dann Wurm neu oben
                                    eng <= E_REPAIR; g_addr <= 0; sub <= 0;
                                end if;
                            end if;
                        elsif skip_req = '1' and over = '0' and mode = M_PLAY and ready_tmr = 0 and init_req = '0' and worm_req = '0' then
                            -- Cheat: naechste Welle
                            skip_req <= '0'; cheated <= '1';
                            s_on <= (others => '0'); bat_on <= '0'; blt_on <= '0';
                            clear_tmr <= 1; sound(6);
                        elsif over = '0' and clear_tmr /= 0 then
                            clear_tmr <= clear_tmr - 1;
                            if clear_tmr = 1 then
                                if wave < 99 then wave <= wave + 1; end if;
                                if wave >= 3 then spd <= 4; end if;
                                if 10 + wave < NS then spawn_worm(10 + wave); else spawn_worm(NS); end if;
                                ready_tmr <= 40;
                            end if;
                        elsif over = '0' and ready_tmr = 0 and init_req = '0' and worm_req = '0' and
                              s_on = (s_on'range => '0') then
                            -- Welle geschafft
                            clear_tmr <= MSG_FR; bat_on <= '0'; blt_on <= '0';
                            sound(6);
                        end if;
                        if init_req = '1' then
                            eng <= E_INIT; ini_a <= 0;
                        end if;
                        bcd_sh <= (others => '0');
                        bcd_sh(19 downto 0) <= to_unsigned(score, 20);
                        bcd_cnt <= 20;

                    when E_REPAIR =>
                        -- angeschlagene Kristalle wieder ganz, je 5 Punkte;
                        -- je Zelle: lesen, warten, auswerten/schreiben, weiterzaehlen
                        if sub = 0 then
                            sub <= 1;
                        elsif sub = 1 then
                            sub <= 2;
                        elsif sub = 2 then
                            if g_q = "01" or g_q = "10" then
                                g_we <= '1'; g_wd <= "11"; add_score(5); sound(9);
                            end if;
                            sub <= 3;
                        else
                            sub <= 0;
                            if g_addr = 2047 then
                                spawn_worm(worm_len); ready_tmr <= MSG_FR;
                                eng <= E_BCD;
                                bcd_sh <= (others => '0');
                                bcd_sh(19 downto 0) <= to_unsigned(score, 20);
                                bcd_cnt <= 20;
                            else
                                g_addr <= g_addr + 1;
                            end if;
                        end if;

                    when E_INIT =>
                        -- Kristallfeld: Zeilen 2..21 mit etwa 5 % Kristallen.
                        -- Adresse und Wert werden gemeinsam gesetzt und im naechsten Takt geschrieben.
                        v := ini_a / 64; w := ini_a mod 64;
                        g_addr <= ini_a; g_we <= '1';
                        if v >= 2 and v <= 21 and w < 40 and unsigned(rnd) < 14 then
                            g_wd <= "11";
                        else
                            g_wd <= "00";
                        end if;
                        if ini_a = 2047 then
                            init_req <= '0';
                            if worm_req = '1' then
                                worm_req <= '0';
                                spawn_worm(worm_len); ready_tmr <= MSG_FR;
                            end if;
                            eng <= E_BCD;
                        else
                            ini_a <= ini_a + 1;
                        end if;

                    when E_BCD =>
                        if bcd_cnt = 0 then
                            for d in 0 to 5 loop
                                score_bcd(d) <= to_integer(bcd_sh(23 + 4 * d downto 20 + 4 * d));
                            end loop;
                            eng <= E_DONE;
                        else
                            sh := bcd_sh;
                            for d in 0 to 5 loop
                                if sh(23 + 4 * d downto 20 + 4 * d) >= 5 then
                                    sh(23 + 4 * d downto 20 + 4 * d) := sh(23 + 4 * d downto 20 + 4 * d) + 3;
                                end if;
                            end loop;
                            bcd_sh <= sh(42 downto 0) & '0';
                            bcd_cnt <= bcd_cnt - 1;
                        end if;

                    when E_DONE =>
                        eng <= E_IDLE;
                end case;

            end if;

            if snd_on then
                snd_start <= '1'; snd_id <= s_id;
            end if;
        end if;
    end process;

    LED1 <= hb;
    LED2 <= '1' when act_cnt /= 0 else '0';
    LED3 <= drv_det(0) or drv_det(1);
    LED4 <= not locked;

    ------------------------------------------------------------------
    -- Texte
    ------------------------------------------------------------------
    msg_big   <= 0 when hs_show = '1' or sec_cred = '1' else
                 9 when mode = M_TITLE else
                 1 when mode = M_OVER else
                 10 when clear_tmr /= 0 else
                 11 when ready_tmr /= 0 and over = '0' and mode = M_PLAY else 0;
    msg_small <= 0 when sec_cred = '1' else
                 2 when hb = '1' and (mode = M_TITLE or mode = M_DEMO or (mode = M_OVER and over_tmr = 0 and hs_entry = '0')) else 0;

    ------------------------------------------------------------------
    -- Bestenliste: im Titelbild nach der halben Leerlaufzeit und nach
    -- GAME OVER; Datei LINDWURM.HIG auf der SD-Karte
    ------------------------------------------------------------------
    hs_show <= '1' when (mode = M_TITLE and idle_cnt >= IDLE_FR / 2 and sec_cred = '0') or (mode = M_OVER and over_tab = '1') else '0';
    G_HS_SCORE: for i in 0 to 5 generate
        hs_score(4 * i + 3 downto 4 * i) <= std_logic_vector(to_unsigned(score_bcd(i), 4));
    end generate;

    hs_left  <= keys(16#4B#) or keys(16#1E#) or j_left;
    hs_right <= keys(16#4D#) or keys(16#20#) or j_right;

    I_HS_STEP: entity work.HS_STEP
        port map(clk => clk, rst => rst, tick => frame_tick, left => hs_left, right => hs_right, delta => drv_delta,
                 m_strobe => m_strobe, m_dx => m_dx,
                 step => hs_step);

    I_HISCORE: entity work.HISCORE
        generic map(FILE_NAME => "LINDWURMHIG", TITLE => "LINDWURM", ENTRY_SEC => 2 * IDLE_SEC, PWR_WAIT => SD_PWR_WAIT)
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
    -- Zeilenvorbereitung: am Zeilenanfang fuer die naechste Zeile
    -- festhalten, welche Glieder sie schneiden
    ------------------------------------------------------------------
    P_PREP: process(clk)
        variable d : integer;
    begin
        if rising_edge(clk) then
            if hcnt = 0 then
                if vcnt = V_TOTAL - 1 then p_y <= 0; else p_y <= vcnt + 1; end if;
            elsif hcnt = 2 then
                for i in 0 to NS - 1 loop
                    d := p_y - s_y(i);
                    if s_on(i) = '1' and d >= 0 and d < 16 then nxt_on(i) <= '1'; else nxt_on(i) <= '0'; end if;
                    nxt_ly(i) <= to_unsigned(d mod 16, 4);
                    nxt_x(i) <= s_x(i);
                    nxt_hd(i) <= s_head(i);
                end loop;
            elsif hcnt = H_TOTAL - 1 then
                cur_on <= nxt_on; cur_ly <= nxt_ly; cur_x <= nxt_x; cur_hd <= nxt_hd;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Bildaufbau in drei Registerstufen
    ------------------------------------------------------------------
    P_PIXEL: process(clk)
        variable x, y        : integer range 0 to 1023;
        variable xu, yu      : unsigned(9 downto 0);
        variable d, ex, ey   : integer;
        variable k           : integer range 0 to NS;
        variable lx, ly      : unsigned(3 downto 0);
        variable sp          : integer range 0 to 3;
        variable cx, cy, r   : integer range 0 to 15;
        variable pal         : integer range 0 to 7;
        variable rr, gg, bb  : std_logic_vector(7 downto 0);
        variable c           : std_logic_vector(23 downto 0);
    begin
        if rising_edge(clk) then
            ---------------- Stufe 1 ----------------
            x := hcnt; y := vcnt;
            xu := to_unsigned(x, 10); yu := to_unsigned(y, 10);

            for i in 0 to NS - 1 loop
                d := x - cur_x(i);
                if cur_on(i) = '1' and d >= 0 and d < 16 then s1_hit(i) <= '1'; else s1_hit(i) <= '0'; end if;
                s1_lx(i) <= to_unsigned(d mod 16, 4);
            end loop;

            if y >= 16 then s1_cry <= r_q; else s1_cry <= "00"; end if;
            s1_cx <= xu(3 downto 0); s1_cy <= yu(3 downto 0);

            d := x - px; s1_pl <= d >= 0 and d < 16 and y >= py and y < py + 16 and die_tmr = 0 and
                                  (mode = M_PLAY or mode = M_DEMO);
            s1_plx <= to_unsigned(d mod 16, 4); s1_ply <= to_unsigned((y - py) mod 16, 4);
            d := x - bat_x; s1_bat <= bat_on = '1' and d >= 0 and d < 16 and y >= bat_y and y < bat_y + 16;
            s1_btx <= to_unsigned(d mod 16, 4); s1_bty <= to_unsigned((y - bat_y) mod 16, 4);
            s1_blt <= blt_on = '1' and (x = blt_x or x = blt_x + 1) and y >= blt_y and y < blt_y + 8;

            -- Explosion: Rauten-Ringe um die Kanonenmitte
            ex := abs (x - (px + 8)); ey := abs (y - (py + 8)); d := ex + ey;
            r := 0;
            s1_exp <= false;
            if die_tmr > DIE_FR - 60 then
                if (d <= 2 * (DIE_FR - die_tmr) and d >= 2 * (DIE_FR - die_tmr) - 4) or
                   (d <= (DIE_FR - die_tmr) and d >= (DIE_FR - die_tmr) - 3) then
                    s1_exp <= true;
                end if;
            end if;

            -- Anzeige oben: Punkte links, Welle in der Mitte, Leben rechts
            s1_hud <= y < 16;
            s1_dig <= false;
            if y >= 2 and y < 14 then
                for i in 0 to 5 loop
                    if digit_on(score_bcd(5 - i), x - (8 + i * 11), y - 2, 8, 12, 2) then s1_dig <= true; end if;
                end loop;
                if digit_on(wave / 10, x - 306, y - 2, 8, 12, 2) or digit_on(wave mod 10, x - 317, y - 2, 8, 12, 2) then
                    s1_dig <= true;
                end if;
            end if;
            s1_life <= false;
            for i in 0 to 6 loop
                if i < lives and over = '0' and y >= 3 and y < 13 and x >= 620 - i * 14 and x < 630 - i * 14 then
                    -- kleines Dreieck
                    if abs (x - (625 - i * 14)) <= (y - 3) / 2 then s1_life <= true; end if;
                end if;
            end loop;

            -- Hoehlenhintergrund mit Verlauf und ein paar Lichtpunkten
            s1_bg_r <= to_unsigned(10 + y / 40, 8);
            s1_bg_b <= to_unsigned(20 + y / 24, 8);
            s1_star <= y >= 16 and (xu(9 downto 3) xor yu(8 downto 2)) = "0110101" and xu(2 downto 0) = "011" and yu(1 downto 0) = "01";

            s1_txt  <= txt_pix = '1' or hs_pix = '1' or cr_pix = '1';
            if hs_pix = '1' then s1_col <= hs_col;
            elsif cr_pix = '1' and cr_hl = '1' then s1_col <= x"FFD040";
            else s1_col <= x"FFFFFF"; end if;
            s1_tbox <= txt_box = '1' or hs_box = '1' or cr_box = '1';
            s1_de   <= hcnt < H_VIS and vcnt < V_VIS;
            if hcnt >= H_VIS + H_FP and hcnt < H_VIS + H_FP + H_SYNC then s1_hs <= '0'; else s1_hs <= '1'; end if;
            if vcnt >= V_VIS + V_FP and vcnt < V_VIS + V_FP + V_SYNC then s1_vs <= '0'; else s1_vs <= '1'; end if;

            ---------------- Stufe 2 ----------------
            -- erstes getroffenes Glied, Bildpunkt aus Kopf- oder Gliedbild
            k := NS;
            for i in NS - 1 downto 0 loop
                if s1_hit(i) = '1' then k := i; end if;
            end loop;
            s2_seg <= 0; s2_shead <= false;
            if k /= NS then
                lx := s1_lx(k); ly := cur_ly(k);
                if cur_hd(k) = '1' then
                    s2_seg <= HEAD_R(to_integer(ly & lx)); s2_shead <= true;
                else
                    s2_seg <= BODY_R(to_integer(ly & lx));
                end if;
            end if;

            -- Kristall als Raute, kleiner je mehr Treffer
            s2_cry <= 0;
            if s1_cry /= "00" then
                case s1_cry is
                    when "11"   => r := 7;
                    when "10"   => r := 5;
                    when others => r := 3;
                end case;
                cx := to_integer(s1_cx); cy := to_integer(s1_cy);
                d := abs (cx - 7) + abs (cy - 7);
                if d <= r then
                    if d = r or d = r - 1 then s2_cry <= 2;          -- Kante
                    elsif cx + cy < 12 and d <= r - 3 then s2_cry <= 3; -- Glanz oben links
                    else s2_cry <= 1;
                    end if;
                end if;
            end if;

            if s1_pl then s2_pl <= PLAYER_R(to_integer(s1_ply & s1_plx)); else s2_pl <= 0; end if;
            if s1_bat then
                if fcnt(2) = '1' then s2_bat <= BATA_R(to_integer(s1_bty & s1_btx));
                else s2_bat <= BATB_R(to_integer(s1_bty & s1_btx)); end if;
            else
                s2_bat <= 0;
            end if;
            s2_blt <= s1_blt; s2_exp <= s1_exp; s2_hud <= s1_hud; s2_dig <= s1_dig; s2_life <= s1_life;
            s2_txt <= s1_txt; s2_col <= s1_col; s2_tbox <= s1_tbox; s2_de <= s1_de; s2_star <= s1_star;
            s2_bg_r <= s1_bg_r; s2_bg_b <= s1_bg_b;
            s2_hs <= s1_hs; s2_vs <= s1_vs;

            ---------------- Stufe 3 ----------------
            pal := (wave - 1) mod 8;
            rr := std_logic_vector(s2_bg_r); gg := x"0A"; bb := std_logic_vector(s2_bg_b);
            if s2_star then rr := x"50"; gg := x"48"; bb := x"70"; end if;
            case s2_cry is
                when 1 => c := CRY_A(pal);
                when 2 => c := CRY_B(pal);
                when 3 => c := CRY_C(pal);
                when others => c := rr & gg & bb;
            end case;
            rr := c(23 downto 16); gg := c(15 downto 8); bb := c(7 downto 0);
            if s2_seg /= 0 then
                if s2_shead then
                    case s2_seg is
                        when 1 => rr := x"E8"; gg := x"B8"; bb := x"20";
                        when 2 => rr := x"60"; gg := x"38"; bb := x"08";
                        when others => rr := x"FF"; gg := x"FF"; bb := x"FF";
                    end case;
                else
                    case s2_seg is
                        when 1 => rr := x"70"; gg := x"C8"; bb := x"28";
                        when 2 => rr := x"38"; gg := x"68"; bb := x"10";
                        when others => rr := x"F0"; gg := x"E8"; bb := x"60";
                    end case;
                end if;
            end if;
            case s2_bat is
                when 1 => rr := x"90"; gg := x"40"; bb := x"C8";
                when 2 => rr := x"50"; gg := x"20"; bb := x"70";
                when 3 => rr := x"FF"; gg := x"40"; bb := x"40";
                when others => null;
            end case;
            case s2_pl is
                when 1 => rr := x"D8"; gg := x"D8"; bb := x"E8";
                when 2 => rr := x"70"; gg := x"70"; bb := x"88";
                when 3 => rr := x"60"; gg := x"F0"; bb := x"FF";
                when others => null;
            end case;
            if s2_blt then rr := x"FF"; gg := x"F0"; bb := x"80"; end if;
            if s2_exp then
                case to_integer(fcnt(2 downto 1)) is
                    when 0 => rr := x"FF"; gg := x"FF"; bb := x"FF";
                    when 1 => rr := x"FF"; gg := x"D0"; bb := x"40";
                    when 2 => rr := x"FF"; gg := x"60"; bb := x"30";
                    when others => rr := x"80"; gg := x"F0"; bb := x"FF";
                end case;
            end if;
            if s2_hud then rr := x"00"; gg := x"00"; bb := x"00"; end if;
            if s2_dig then
                rr := x"E0"; gg := x"E0"; bb := x"F0";
                if cheated = '1' then gg := x"90"; bb := x"30"; end if; -- zaehlt nicht
            end if;
            if s2_life then rr := x"D8"; gg := x"D8"; bb := x"E8"; end if;
            if s2_tbox then
                rr := "00" & rr(7 downto 2); gg := "00" & gg(7 downto 2); bb := "00" & bb(7 downto 2);
            end if;
            if s2_txt then rr := s2_col(23 downto 16); gg := s2_col(15 downto 8); bb := s2_col(7 downto 0); end if;
            if not s2_de then rr := x"00"; gg := x"00"; bb := x"00"; end if;

            if HDMI_FORMAT then
                V_R <= "00" & rr; V_G <= "00" & gg;
                if s2_de then V_B <= "10" & bb; else V_B <= "00" & bb; end if;
            else
                V_R <= rr & "00"; V_G <= gg & "00"; V_B <= bb & "00";
            end if;
            V_HSYNC <= s2_hs;
            V_VSYNC <= s2_vs;
        end if;
    end process;

end architecture rtl;
