------------------------------------------------------------------------
-- Himmelswacht - Raketenabwehr-Spiel fuer die Suska-IV-B (IV-BH, HDMI)
--
-- Eigenstaendiger Core ohne Suska-IP, Bild 640x480 @ 60 Hz.
-- Von oben fallen Raketen auf sechs Staedte und drei Abschussrampen.
-- Mit dem Fadenkreuz zielen, Feuer schickt eine Abfangrakete von der
-- naechsten Rampe mit Munition dorthin. Am Ziel entsteht eine Explosion;
-- jede Rakete, die hineinfliegt, ist abgefangen (25 Punkte) und
-- explodiert selbst (Kettenreaktion). Nach jeder Welle gibt es Punkte
-- fuer Munition (5) und Staedte (100), die Rampen werden aufgefuellt.
-- Sind alle Staedte zerstoert, ist das Spiel vorbei ("GAME OVER").
--
-- Ablauf: Nach dem Einschalten Titelbild mit "PRESS BUTTON TO PLAY",
-- Feuer startet ein Spiel. Kommt IDLE_SEC Sekunden lang keine Eingabe
-- (im Spiel viermal so lange), spielt der Computer vor.
-- Feuer startet dann ein Spiel, jede andere Eingabe fuehrt zum Titelbild.
-- Nach "GAME OVER" ist Feuer 3 s gesperrt.
--
-- Steuerung (ueber den AVR, IKBD-Protokoll), alles gleichzeitig nutzbar:
--   Maus            : Fadenkreuz, linke Taste feuert
--   Tastatur        : Cursortasten, Leertaste feuert
--   Joystick 1      : Fadenkreuz, Feuer
--   Driving Control.: an Joystick 1, Drehen bewegt das Fadenkreuz
--                     waagerecht (hoch/runter dann per Tastatur)
-- Die Maus ist eingeschaltet; Joystick 0 teilt sich beim Atari den
-- Anschluss mit ihr und wird deshalb nicht gemeldet.
--
-- Schalter (CONFIG, '1' = oben): CONFIG(10): Ton an/aus.
-- LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller
--       erkannt, LED4 PLL nicht eingerastet.
--
-- Darstellung ohne Bildspeicher: Waehrend jeder Zeile berechnet P_PREP
-- fuer die naechste Zeile, von wo bis wo jede Raketenspur und jede
-- Explosion sie schneidet (je ein Intervall). Beim Bildaufbau werden
-- nur noch diese Intervalle verglichen.
------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity HIMMELSWACHT_IV_B is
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
end entity HIMMELSWACHT_IV_B;

architecture rtl of HIMMELSWACHT_IV_B is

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
    constant GROUND_Y : integer := 440;  -- Oberkante Boden, hier schlagen Raketen ein
    constant LAUNCH_Y : integer := 428;  -- Startpunkt der Abfangraketen (Spitze der Rampe)
    constant CH_TOP   : integer := 40;   -- Fadenkreuz: oberste Zeile
    constant CH_BOT   : integer := LAUNCH_Y - 16;
    constant FP       : integer := 6;    -- Festkomma: 6 Nachkommabits
    constant NE       : integer := 8;    -- feindliche Raketen gleichzeitig
    constant NI       : integer := 4;    -- Abfangraketen gleichzeitig
    constant NX       : integer := 8;    -- Explosionen gleichzeitig
    constant NO       : integer := NE + NI + NX; -- Objekte mit Zeilenintervall
    constant AMMO0    : integer := 10;
    constant I_SPEED  : integer := 7 * 64; -- Abfangrakete, Pixel pro Bild (Festkomma)
    constant R_BIG    : integer := 26;   -- Explosion der Abfangrakete
    constant R_SMALL  : integer := 14;   -- Explosion einer getroffenen oder einschlagenden Rakete

    type int3_t is array (0 to 2) of integer range 0 to 639;
    constant SILO_X   : int3_t := (40, 320, 600);
    type int6_t is array (0 to 5) of integer range 0 to 639;
    constant CITY_X   : int6_t := (92, 162, 232, 368, 438, 508); -- linke Kante, 40 breit
    type int9_t is array (0 to 8) of integer range 0 to 639;
    constant TARGET_X : int9_t := (112, 182, 252, 388, 458, 528, 40, 320, 600);
    type h10_t is array (0 to 9) of integer range 0 to 20;
    constant CITY_H   : h10_t := (7, 12, 9, 15, 6, 11, 16, 8, 13, 9);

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

    -- Fadenkreuz
    signal chx       : integer range 0 to 639 := 320;
    signal chy       : integer range 0 to 479 := 240;
    signal fire_old  : std_logic := '0';

    -- feindliche Raketen: Start (sx, 0), Kopf hy (Festkomma), Steigung sl = dx/dy (Festkomma)
    type xs_t   is array (0 to NE - 1) of integer range 0 to 639;
    type ys_t   is array (0 to NE - 1) of integer range 0 to 511;
    type hyf_t  is array (0 to NE - 1) of integer range 0 to 32767;
    type esl_t  is array (0 to NE - 1) of integer range -128 to 127;
    signal e_on      : std_logic_vector(0 to NE - 1) := (others => '0');
    signal e_sx      : xs_t := (others => 0);
    signal e_hy      : hyf_t := (others => 0);
    signal e_sl      : esl_t := (others => 0);
    signal e_hx      : xs_t := (others => 0);
    signal e_hyp     : ys_t := (others => 0);

    -- Abfangraketen: Start (bx, LAUNCH_Y), Ziel (tx, ty), Kopf hy (Festkomma)
    type ix_t   is array (0 to NI - 1) of integer range 0 to 639;
    type iy_t   is array (0 to NI - 1) of integer range 0 to 511;
    type ihyf_t is array (0 to NI - 1) of integer range 0 to 32767;
    type isl_t  is array (0 to NI - 1) of integer range -4095 to 4095;
    signal i_on      : std_logic_vector(0 to NI - 1) := (others => '0');
    signal i_bx, i_tx, i_hx : ix_t := (others => 0);
    signal i_ty, i_hyp : iy_t := (others => 0);
    signal i_hy      : ihyf_t := (others => 0);
    signal i_sl      : isl_t := (others => 0);

    -- Explosionen
    type xx_t   is array (0 to NX - 1) of integer range 0 to 639;
    type xy_t   is array (0 to NX - 1) of integer range 0 to 511;
    type xr_t   is array (0 to NX - 1) of integer range 0 to 31;
    signal x_on      : std_logic_vector(0 to NX - 1) := (others => '0');
    signal x_grow    : std_logic_vector(0 to NX - 1) := (others => '0');
    signal x_cx      : xx_t := (others => 0);
    signal x_cy      : xy_t := (others => 0);
    signal x_r, x_rmax : xr_t := (others => 0);

    -- Staedte, Rampen, Welle, Punkte
    signal city      : std_logic_vector(0 to 5) := (others => '1');
    type ammo_t is array (0 to 2) of integer range 0 to 20; -- 20 nur mit Cheat
    signal ammo      : ammo_t := (others => AMMO0);
    signal wave      : integer range 1 to 99 := 1;
    signal w_total   : integer range 0 to 63 := 10;
    signal w_spawned : integer range 0 to 63 := 0;
    signal spawn_tmr : integer range 0 to 255 := 120;
    signal e_speed   : integer range 0 to 255 := 25;
    signal score     : integer range 0 to 999999 := 0;
    type bcd6_t is array (0 to 5) of integer range 0 to 9;
    signal score_bcd : bcd6_t := (others => 0);
    signal over      : std_logic := '1';  -- kein Spiel aktiv (Titel oder Spielende)
    -- Betriebsart: Titelbild, Spiel, Vorfuehrung (Computer spielt), Spielende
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

    -- Gast aus dem Spiel Lindwurm: kriecht selten unten durch den Boden,
    -- ohne Wirkung auf das Spiel. gw_x ist das linke Ende (96 Pixel lang).
    constant GW_Y    : integer := 469;    -- Mitte
    signal gw_on, gw_left : std_logic := '0';
    signal gw_x      : integer range -128 to 767 := 0;
    signal gw_tmr    : integer range 0 to 8191 := 0; -- Bilder bis zum Auftritt
    signal gw1_in, gw_hit, gw_head, gw_eye, gw_alt : std_logic := '0';
    signal gw1_seg   : integer range 0 to 7 := 0;
    signal gw1_dx    : integer range 0 to 11 := 0;
    signal gw1_y     : integer range -512 to 511 := 0;

    -- Cheats und Danksagung
    signal sec_armed, sec_skip, sec_cred, hs_egg : std_logic;
    signal en_code, en_skip, en_cred : std_logic;
    signal armed_old, skip_req : std_logic := '0';
    signal cheated   : std_logic := '0';  -- Punkte zaehlen nicht fuer die Bestenliste
    signal cr_pix, cr_hl, cr_box : std_logic;
    signal s1_gw     : std_logic := '0';
    signal s1_gwc    : std_logic_vector(2 downto 0) := "000";
    signal s1_col    : std_logic_vector(23 downto 0) := (others => '1');
    constant AMMO_C  : integer := 20;     -- Munition je Rampe mit Cheat
    signal ammo_full : integer range 0 to AMMO_C := AMMO0;
    signal over_tab  : std_logic := '0';  -- nach GAME OVER: Bestenliste zeigen
    signal pause_tmr : integer range 0 to 255 := 0; -- Pause nach einer Welle
    signal lfsr      : std_logic_vector(15 downto 0) := x"ACE1";
    signal auto_tmr  : integer range 0 to 63 := 0;

    signal snd_start : std_logic := '0';
    signal snd_id    : integer range 0 to 15 := 0;
    signal hb        : std_logic := '0';
    signal act_cnt   : integer range 0 to 7 := 0;

    -- Spiel-Engine: laeuft nach jedem Bild einmal durch alle Schritte
    type eng_t is (E_IDLE, E_INPUT, E_LAUNCH, E_LDIV, E_EMOVE, E_IMOVE, E_XUPD,
                   E_COLL, E_SPAWN, E_SDIV, E_WAVE, E_BCD, E_DONE);
    signal eng       : eng_t := E_IDLE;
    signal idx       : integer range 0 to 15 := 0;
    signal kdx       : integer range 0 to 15 := 0;
    signal sub       : integer range 0 to 3 := 0;
    signal fire_req  : std_logic := '0';
    signal slot      : integer range 0 to 15 := 0;
    signal sgn       : std_logic := '0';
    signal prod      : integer range -2097152 to 2097151 := 0;
    signal cdx, cdy  : integer range 0 to 1023 := 0;
    signal bcd_sh    : unsigned(43 downto 0) := (others => '0'); -- 20 Bit Binaer + 6 BCD-Ziffern
    signal bcd_cnt   : integer range 0 to 20 := 0;

    -- Dividierer
    signal div_start : std_logic := '0';
    signal div_num   : natural range 0 to 2**18 - 1 := 0;
    signal div_den   : natural range 1 to 1023 := 1;
    signal div_busy  : std_logic;
    signal div_q     : natural range 0 to 2**18 - 1;

    -- Zeilen-Intervalle: nxt wird waehrend der Zeile berechnet, cur gilt beim Bildaufbau
    type span_t is array (0 to NO - 1) of integer range -1024 to 2047;
    signal nxt_a, nxt_b, cur_a, cur_b : span_t := (others => 0);
    signal nxt_on, cur_on : std_logic_vector(0 to NO - 1) := (others => '0');
    signal p_obj     : integer range 0 to NO := NO;
    signal p_sub     : integer range 0 to 1 := 0;
    signal p_y       : integer range 0 to 1023 := 0;
    signal p_prod    : integer range -4194304 to 4194303 := 0;
    signal p_rem     : integer range 0 to 1023 := 0;

    -- isqrt-Tabelle fuer die Kreise (0..1023 -> 0..31)
    type sq_rom_t is array (0 to 1023) of integer range 0 to 31;
    function sq_rom return sq_rom_t is
        variable t : sq_rom_t;
        variable w : integer;
    begin
        for i in 0 to 1023 loop
            w := 0;
            while (w + 1) * (w + 1) <= i and w < 31 loop w := w + 1; end loop;
            t(i) := w;
        end loop;
        return t;
    end function;
    constant ISQRT : sq_rom_t := sq_rom;
    signal p_w       : integer range 0 to 31 := 0;

    -- Bildaufbau, Stufe 1
    signal s1_sky_r, s1_sky_b : std_logic_vector(7 downto 0) := (others => '0');
    signal s1_star, s1_star2, s1_gnd, s1_gline, s1_bld, s1_win, s1_rub : boolean := false;
    signal s1_silo, s1_ammo, s1_in_e, s1_in_i, s1_in_x, s1_head, s1_mark : boolean := false;
    signal s1_cross, s1_score, s1_wave, s1_de, s1_txt, s1_tbox : boolean := false;
    signal s1_xk     : integer range 0 to NX - 1 := 0;
    signal s1_hs, s1_vs : std_logic := '1';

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

    -- floor(v / 64) fuer vorzeichenbehaftete Werte
    function fdiv64(v : integer) return integer is
    begin
        return to_integer(shift_right(to_signed(v, 24), FP));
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

    I_SOUND: entity work.SKY_SOUND
        port map(
            clk => clk, rst => rst, enable => cfg_s2(10), frame_tick => frame_tick,
            snd_start => snd_start, snd_id => snd_id,
            DAC_SCLK => DAC_SCLK, DAC_SDATA => DAC_SDATA, DAC_SYNCn => DAC_SYNCn, DAC_LDACn => DAC_LDACn);

    I_DIV: entity work.SERIAL_DIV
        generic map(W => 18)
        port map(clk => clk, start => div_start, num => div_num, den => div_den, busy => div_busy, q => div_q);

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
        variable mx, my, qx, qy, v, w, best, bd : integer;
        variable fire, any_on, user, fire_edge, auto_fire : std_logic;
        variable s_on   : boolean;
        variable s_id   : integer range 0 to 15;
        variable fx     : integer range 0 to 15;
        variable lowest : integer;
        variable sh     : unsigned(43 downto 0);

        procedure sound(id : integer) is
        begin
            if not s_on or id > s_id then s_on := true; s_id := id; end if;
        end procedure;

        -- freie Explosion suchen und starten
        procedure explode(cx, cy, rmax : integer) is
            variable f : integer;
        begin
            f := -1;
            for k in NX - 1 downto 0 loop
                if x_on(k) = '0' then f := k; end if;
            end loop;
            if f >= 0 then
                x_on(f) <= '1'; x_grow(f) <= '1';
                x_cx(f) <= clamp(cx, 0, 639); x_cy(f) <= clamp(cy, 0, 479);
                x_r(f) <= 1; x_rmax(f) <= rmax;
            end if;
        end procedure;

        -- Spielfeld auf Anfang; over = '1': kein Spiel (Titelbild)
        procedure clear_field(ov : std_logic) is
        begin
            e_on <= (others => '0'); i_on <= (others => '0'); x_on <= (others => '0');
            city <= (others => '1'); ammo <= (others => AMMO0);
            wave <= 1; w_total <= 10; w_spawned <= 0; spawn_tmr <= 120; e_speed <= 25;
            score <= 0; over <= ov; pause_tmr <= 0;
            gw_on <= '0'; gw_tmr <= 2700 + to_integer(unsigned(lfsr(10 downto 0)));
            cheated <= '0'; skip_req <= '0';
            ammo_full <= AMMO0;
        end procedure;

        -- nach clear_field: Spiel mit Cheat, wenn der Code eingegeben wurde
        procedure cheat_start is
        begin
            if sec_armed = '1' then
                ammo <= (others => AMMO_C); ammo_full <= AMMO_C; cheated <= '1';
            end if;
        end procedure;
    begin
        if rising_edge(clk) then
            lfsr <= lfsr(14 downto 0) & (lfsr(15) xor lfsr(13) xor lfsr(12) xor lfsr(10));
            if rx_strobe = '1' then act_cnt <= 7; end if;
            snd_start <= '0';
            hs_check <= '0'; hs_inv <= '0';
            div_start <= '0';
            s_on := false; s_id := 0;

            armed_old <= sec_armed;
            if sec_armed = '1' and armed_old = '0' then sound(14); end if;
            if hs_egg = '1' then sound(10); end if;
            if sec_skip = '1' then skip_req <= '1'; end if;

            -- Mausbewegung sammeln
            if m_strobe = '1' then
                macc_x <= clamp(macc_x + m_dx, -2048, 2047);
                macc_y <= clamp(macc_y - m_dy, -2048, 2047); -- IKBD: dy positiv = nach unten
            end if;

            if rst = '1' then
                clear_field('1');
                mode <= M_TITLE; idle_cnt <= 0; over_tmr <= 0; over_tab <= '0'; hs_inv_old <= '0';
                eng <= E_IDLE; chx <= 320; chy <= 240; fire_old <= '0';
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
                        -- Fadenkreuz
                        mx := macc_x; my := macc_y;
                        if m_strobe = '1' then
                            macc_x <= m_dx; macc_y <= -m_dy;
                        else
                            macc_x <= 0; macc_y <= 0;
                        end if;
                        qx := chx + mx - drv_delta * 8;
                        qy := chy - my;
                        if keys(16#4B#) = '1' or j_left = '1'  then qx := qx - 5; end if;
                        if keys(16#4D#) = '1' or j_right = '1' then qx := qx + 5; end if;
                        if keys(16#48#) = '1' or j_up = '1'    then qy := qy - 5; end if;
                        if keys(16#50#) = '1' or j_down = '1'  then qy := qy + 5; end if;
                        fire := keys(16#39#) or j_fire or m_btn(1);
                        fire_old <= fire;
                        fire_req <= '0';
                        fire_edge := fire and not fire_old;

                        -- Eingabe vom Benutzer? (fuer Titelbild, Vorfuehrung)
                        user := '0';
                        if keys /= (keys'range => '0') or j_up = '1' or j_down = '1' or j_left = '1' or
                           j_right = '1' or j_fire = '1' or drv_delta /= 0 or mx /= 0 or my /= 0 or m_btn /= "00" then
                            user := '1';
                        end if;
                        if user = '1' then idle_cnt <= 0;
                        elsif idle_cnt < 4 * IDLE_FR then idle_cnt <= idle_cnt + 1;
                        end if;

                        -- Vorfuehrung: auf die tiefste Rakete zielen, etwas vorgehalten
                        auto_fire := '0';
                        if mode = M_DEMO then
                            if auto_tmr = 0 then
                                auto_tmr <= 20;
                                lowest := -1; bd := 0;
                                for i in 0 to NE - 1 loop
                                    if e_on(i) = '1' and e_hyp(i) > bd and e_hyp(i) < CH_BOT then
                                        bd := e_hyp(i); lowest := i;
                                    end if;
                                end loop;
                                if lowest >= 0 then
                                    qx := e_hx(lowest) + fdiv64(e_sl(lowest) * 24);
                                    qy := e_hyp(lowest) + 24;
                                    auto_fire := '1';
                                end if;
                            else
                                auto_tmr <= auto_tmr - 1;
                            end if;
                        end if;
                        chx <= clamp(qx, 8, 631);
                        chy <= clamp(qy, CH_TOP, CH_BOT);

                        hs_inv_old <= hs_entry;
                        case mode is
                            when M_TITLE =>
                                if fire_edge = '1' then
                                    clear_field('0'); mode <= M_PLAY; cheat_start;
                                elsif idle_cnt >= IDLE_FR then
                                    clear_field('0'); mode <= M_DEMO;
                                end if;
                            when M_PLAY =>
                                if fire_edge = '1' and pause_tmr = 0 then fire_req <= '1'; end if;
                                if idle_cnt >= 4 * IDLE_FR then
                                    clear_field('0'); mode <= M_DEMO;
                                end if;
                            when M_DEMO =>
                                if fire_edge = '1' then
                                    clear_field('0'); mode <= M_PLAY; cheat_start;
                                elsif user = '1' then
                                    clear_field('1'); mode <= M_TITLE;
                                elsif auto_fire = '1' and pause_tmr = 0 then
                                    fire_req <= '1';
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
                        eng <= E_LAUNCH;

                    when E_LAUNCH =>
                        eng <= E_EMOVE; idx <= 0; sub <= 0;
                        if fire_req = '1' then
                            -- naechste Rampe mit Munition, freier Platz
                            best := -1; bd := 1000;
                            for s in 0 to 2 loop
                                if ammo(s) /= 0 and abs (chx - SILO_X(s)) < bd then
                                    bd := abs (chx - SILO_X(s)); best := s;
                                end if;
                            end loop;
                            fx := 15;
                            for k in NI - 1 downto 0 loop
                                if i_on(k) = '0' then fx := k; end if;
                            end loop;
                            if best < 0 then
                                sound(6);
                            elsif fx /= 15 then
                                ammo(best) <= ammo(best) - 1;
                                slot <= fx;
                                i_bx(fx) <= SILO_X(best); i_tx(fx) <= chx; i_ty(fx) <= chy;
                                i_hy(fx) <= LAUNCH_Y * 64; i_hyp(fx) <= LAUNCH_Y; i_hx(fx) <= SILO_X(best);
                                -- Steigung (tx - bx) / (LAUNCH_Y - ty)
                                if chx >= SILO_X(best) then
                                    div_num <= (chx - SILO_X(best)) * 64; sgn <= '0';
                                else
                                    div_num <= (SILO_X(best) - chx) * 64; sgn <= '1';
                                end if;
                                div_den <= LAUNCH_Y - chy;
                                div_start <= '1';
                                sound(0);
                                eng <= E_LDIV;
                            end if;
                        end if;

                    when E_LDIV =>
                        if div_busy = '0' then
                            if sgn = '1' then i_sl(slot) <= -clamp(div_q, 0, 4095); else i_sl(slot) <= clamp(div_q, 0, 4095); end if;
                            i_on(slot) <= '1';
                            eng <= E_EMOVE; idx <= 0; sub <= 0;
                        end if;

                    when E_EMOVE =>
                        -- feindliche Raketen: Kopf weiter, x aus der Steigung
                        if e_on(idx) = '0' then
                            sub <= 0;
                            if idx = NE - 1 then eng <= E_IMOVE; idx <= 0; else idx <= idx + 1; end if;
                        elsif sub = 0 then
                            v := e_hy(idx) + e_speed;
                            e_hy(idx) <= v; e_hyp(idx) <= v / 64;
                            sub <= 1;
                        elsif sub = 1 then
                            prod <= e_hyp(idx) * e_sl(idx);
                            sub <= 2;
                        else
                            e_hx(idx) <= clamp(e_sx(idx) + fdiv64(prod), 0, 639);
                            sub <= 0;
                            if e_hyp(idx) >= GROUND_Y then
                                -- Einschlag
                                e_on(idx) <= '0';
                                v := clamp(e_sx(idx) + fdiv64(prod), 0, 639);
                                explode(v, GROUND_Y - 2, R_SMALL);
                                sound(2);
                                for c in 0 to 5 loop
                                    if city(c) = '1' and v >= CITY_X(c) - 4 and v < CITY_X(c) + 44 then
                                        city(c) <= '0'; sound(3);
                                    end if;
                                end loop;
                                for s in 0 to 2 loop
                                    if abs (v - SILO_X(s)) < 24 then ammo(s) <= 0; end if;
                                end loop;
                            end if;
                            if idx = NE - 1 then eng <= E_IMOVE; idx <= 0; else idx <= idx + 1; end if;
                        end if;

                    when E_IMOVE =>
                        if i_on(idx) = '0' then
                            sub <= 0;
                            if idx = NI - 1 then eng <= E_XUPD; idx <= 0; else idx <= idx + 1; end if;
                        elsif sub = 0 then
                            v := i_hy(idx) - I_SPEED;
                            if v <= i_ty(idx) * 64 then
                                -- am Ziel: Explosion
                                i_on(idx) <= '0';
                                explode(i_tx(idx), i_ty(idx), R_BIG);
                                if idx = NI - 1 then eng <= E_XUPD; idx <= 0; else idx <= idx + 1; end if;
                            else
                                i_hy(idx) <= v; i_hyp(idx) <= v / 64;
                                sub <= 1;
                            end if;
                        elsif sub = 1 then
                            prod <= (LAUNCH_Y - i_hyp(idx)) * i_sl(idx);
                            sub <= 2;
                        else
                            i_hx(idx) <= clamp(i_bx(idx) + fdiv64(prod), 0, 639);
                            sub <= 0;
                            if idx = NI - 1 then eng <= E_XUPD; idx <= 0; else idx <= idx + 1; end if;
                        end if;

                    when E_XUPD =>
                        -- Explosionen wachsen bis rmax, dann schrumpfen sie
                        for k in 0 to NX - 1 loop
                            if x_on(k) = '1' then
                                if x_grow(k) = '1' then
                                    if x_r(k) >= x_rmax(k) then x_grow(k) <= '0'; else x_r(k) <= x_r(k) + 1; end if;
                                elsif fcnt(0) = '1' then
                                    if x_r(k) <= 1 then x_on(k) <= '0'; x_r(k) <= 0; else x_r(k) <= x_r(k) - 1; end if;
                                end if;
                            end if;
                        end loop;
                        eng <= E_COLL; idx <= 0; kdx <= 0; sub <= 0;

                    when E_COLL =>
                        -- jede Rakete gegen jede Explosion, zwei Takte pro Paar
                        if sub = 0 then
                            if e_on(idx) = '1' and x_on(kdx) = '1' then
                                cdx <= abs (e_hx(idx) - x_cx(kdx));
                                cdy <= abs (e_hyp(idx) - x_cy(kdx));
                                sub <= 1;
                            elsif e_on(idx) = '0' or kdx = NX - 1 then
                                kdx <= 0;
                                if idx = NE - 1 then eng <= E_SPAWN; else idx <= idx + 1; end if;
                            else
                                kdx <= kdx + 1;
                            end if;
                        else
                            sub <= 0;
                            if cdx < 32 and cdy < 32 and cdx * cdx + cdy * cdy <= x_r(kdx) * x_r(kdx) then
                                e_on(idx) <= '0';
                                score <= clamp(score + 25, 0, 999999);
                                explode(e_hx(idx), e_hyp(idx), R_SMALL);
                                sound(1);
                                kdx <= 0;
                                if idx = NE - 1 then eng <= E_SPAWN; else idx <= idx + 1; end if;
                            elsif kdx = NX - 1 then
                                kdx <= 0;
                                if idx = NE - 1 then eng <= E_SPAWN; else idx <= idx + 1; end if;
                            else
                                kdx <= kdx + 1;
                            end if;
                        end if;

                    when E_SPAWN =>
                        eng <= E_WAVE;
                        if over = '0' and pause_tmr = 0 then
                            if spawn_tmr /= 0 then
                                spawn_tmr <= spawn_tmr - 1;
                            elsif w_spawned < w_total then
                                fx := 15;
                                for k in NE - 1 downto 0 loop
                                    if e_on(k) = '0' then fx := k; end if;
                                end loop;
                                if fx /= 15 then
                                    slot <= fx;
                                    qx := 64 + to_integer(unsigned(lfsr(8 downto 0)));      -- 64..575
                                    v  := to_integer(unsigned(lfsr(12 downto 9)));           -- 0..15
                                    if v > 8 then v := v - 7; end if;                       -- Ziel 0..8
                                    e_sx(fx) <= qx; e_hy(fx) <= 0; e_hyp(fx) <= 0; e_hx(fx) <= qx;
                                    if TARGET_X(v) >= qx then
                                        div_num <= (TARGET_X(v) - qx) * 64; sgn <= '0';
                                    else
                                        div_num <= (qx - TARGET_X(v)) * 64; sgn <= '1';
                                    end if;
                                    div_den <= GROUND_Y;
                                    div_start <= '1';
                                    w_spawned <= w_spawned + 1;
                                    -- naechster Abstand: kuerzer mit jeder Welle, etwas Zufall
                                    w := 100 - 6 * wave;
                                    if w < 24 then w := 24; end if;
                                    spawn_tmr <= w + to_integer(unsigned(lfsr(15 downto 10)));
                                    eng <= E_SDIV;
                                end if;
                            end if;
                        end if;

                    when E_SDIV =>
                        if div_busy = '0' then
                            if sgn = '1' then e_sl(slot) <= -clamp(div_q, 0, 127); else e_sl(slot) <= clamp(div_q, 0, 127); end if;
                            e_on(slot) <= '1';
                            eng <= E_WAVE;
                        end if;

                    when E_WAVE =>
                        eng <= E_BCD;
                        -- Gast am Boden
                        if over = '0' then
                            if gw_on = '1' then
                                if (gw_left = '1' and gw_x <= -110) or (gw_left = '0' and gw_x >= 650) then
                                    gw_on <= '0'; gw_tmr <= 4096 + to_integer(unsigned(lfsr(11 downto 0)));
                                elsif gw_left = '1' then gw_x <= gw_x - 1;
                                else gw_x <= gw_x + 1; end if;
                            elsif gw_tmr /= 0 then
                                gw_tmr <= gw_tmr - 1;
                            else
                                gw_on <= '1'; gw_left <= lfsr(3);
                                if lfsr(3) = '1' then gw_x <= 645; else gw_x <= -105; end if;
                            end if;
                        end if;
                        if over = '0' then
                            if city = "000000" then
                                over <= '1'; sound(5);
                                if mode = M_DEMO then
                                    -- Vorfuehrung zu Ende: zurueck zum Titelbild
                                    clear_field('1'); mode <= M_TITLE; idle_cnt <= 0;
                                else
                                    mode <= M_OVER; over_tmr <= 180; over_tab <= '0';
                                end if;
                            elsif skip_req = '1' and mode = M_PLAY then
                                -- Cheat: Himmel leeren, naechste Welle
                                skip_req <= '0'; cheated <= '1';
                                e_on <= (others => '0'); i_on <= (others => '0'); x_on <= (others => '0');
                                w_spawned <= w_total; pause_tmr <= 1; sound(4);
                            elsif pause_tmr /= 0 then
                                pause_tmr <= pause_tmr - 1;
                                if pause_tmr = 1 then
                                    -- naechste Welle
                                    if wave < 99 then wave <= wave + 1; end if;
                                    if w_total < 40 then w_total <= w_total + 2; end if;
                                    w_spawned <= 0; spawn_tmr <= 60;
                                    if e_speed < 120 then e_speed <= e_speed + 6; end if;
                                    ammo <= (others => ammo_full);
                                end if;
                            elsif w_spawned = w_total and e_on = "00000000" and i_on = "0000" and x_on = "00000000" then
                                -- Welle geschafft: Bonus
                                v := 5 * (ammo(0) + ammo(1) + ammo(2));
                                for c in 0 to 5 loop
                                    if city(c) = '1' then v := v + 100; end if;
                                end loop;
                                score <= clamp(score + v, 0, 999999);
                                pause_tmr <= 150;
                                sound(4);
                            end if;
                        end if;
                        bcd_sh <= (others => '0');
                        bcd_sh(19 downto 0) <= to_unsigned(score, 20);
                        bcd_cnt <= 20;

                    when E_BCD =>
                        -- Binaer -> BCD (double dabble), ein Bit pro Takt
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

            if s_on then
                snd_start <= '1'; snd_id <= s_id;
            end if;
        end if;
    end process;

    LED1 <= hb;

    ------------------------------------------------------------------
    -- Texte: Titel, "PRESS BUTTON TO PLAY", "GAME OVER"
    ------------------------------------------------------------------
    msg_big   <= 0 when hs_show = '1' or sec_cred = '1' else
                 7 when mode = M_TITLE else 1 when mode = M_OVER else 0;
    msg_small <= 0 when sec_cred = '1' else
                 2 when hb = '1' and (mode = M_TITLE or mode = M_DEMO or (mode = M_OVER and over_tmr = 0 and hs_entry = '0')) else 0;

    ------------------------------------------------------------------
    -- Bestenliste: im Titelbild nach der halben Leerlaufzeit und nach
    -- GAME OVER; Datei HIMMELSW.HIG auf der SD-Karte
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
        generic map(FILE_NAME => "HIMMELSWHIG", TITLE => "HIMMELSWACHT", ENTRY_SEC => 2 * IDLE_SEC, PWR_WAIT => SD_PWR_WAIT)
        port map(clk => clk, rst => rst, hcnt => hcnt, vcnt => vcnt, score => hs_score, check => hs_check,
                 entry => hs_entry, in_v => hs_inv, step => hs_step, fire => hs_fire, show => hs_show,
                 pix => hs_pix, hl => hs_hl, box => hs_box, col => hs_col, egg => hs_egg,
                 SD_CDn => SDC1_CDn, SD_WP => SDC1_WP, SD_PWRn => SDC1_PWRn, SD_CSn => SDC1_CSn,
                 SD_CLK => SDC1_CLK, SD_MOSI => SDC1_MOSI, SD_MISO => SDC1_MISO);

    ------------------------------------------------------------------
    -- Gast am Boden zeichnen: acht runde Glieder, die sich schlaengeln,
    -- zwei Takte im Voraus
    ------------------------------------------------------------------
    P_GUEST: process(clk)
        type wig_t is array (0 to 7) of integer range -2 to 2;
        constant WIG : wig_t := (0, 1, 2, 1, 0, -1, -2, -1);
        type half_t is array (0 to 5) of integer range 0 to 5;
        constant HALF : half_t := (5, 5, 5, 4, 3, 2);
        variable d, dy, ax : integer range -1023 to 1023;
        variable hseg : integer range 0 to 7;
        variable ph : unsigned(9 downto 0);
    begin
        if rising_edge(clk) then
            -- Stufe 1: welches Glied
            d := hcnt + 2 - gw_x;
            gw1_in <= '0'; gw1_seg <= 0; gw1_dx <= 0;
            if gw_on = '1' and d >= 0 and d < 96 then
                gw1_in <= '1'; gw1_seg <= d / 12; gw1_dx <= d mod 12;
            end if;
            ph := to_unsigned(gw_x + 128, 10);
            gw1_y <= clamp(vcnt - GW_Y, -512, 511);
            -- Stufe 2: im Kreis?
            if gw_left = '1' then hseg := 0; else hseg := 7; end if;
            dy := gw1_y - WIG((gw1_seg + to_integer(ph(4 downto 2))) mod 8);
            ax := abs (gw1_dx - 6);
            gw_hit <= '0'; gw_head <= '0'; gw_eye <= '0'; gw_alt <= '0';
            if gw1_in = '1' and abs dy <= 5 then
                if ax <= HALF(abs dy) then gw_hit <= '1'; end if;
            end if;
            if gw1_seg = hseg then gw_head <= '1'; end if;
            if gw1_seg = hseg and dy >= -2 and dy <= -1 and
               ((gw_left = '1' and gw1_dx >= 3 and gw1_dx <= 4) or (gw_left = '0' and gw1_dx >= 8 and gw1_dx <= 9)) then
                gw_eye <= '1';
            end if;
            if gw1_seg mod 2 = 1 then gw_alt <= '1'; end if;
        end if;
    end process;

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
    LED2 <= '1' when act_cnt /= 0 else '0';
    LED3 <= drv_det(0) or drv_det(1);
    LED4 <= not locked;

    ------------------------------------------------------------------
    -- Zeilenvorbereitung: Intervalle der Spuren und Explosionen fuer
    -- die naechste Zeile, zwei Takte pro Objekt
    ------------------------------------------------------------------
    P_PREP: process(clk)
        variable y, a, b, o, dy, r : integer;
    begin
        if rising_edge(clk) then
            if hcnt = 0 then
                if vcnt = V_TOTAL - 1 then p_y <= 0; else p_y <= vcnt + 1; end if;
                p_obj <= 0; p_sub <= 0;
            elsif p_obj < NO then
                y := p_y; o := p_obj;
                if o < NE then
                    -- feindliche Rakete: Spur von (sx, 0) bis zum Kopf
                    if p_sub = 0 then
                        p_prod <= y * e_sl(o);
                        p_sub <= 1;
                    else
                        a := e_sx(o) + fdiv64(p_prod);
                        b := e_sx(o) + fdiv64(p_prod + e_sl(o));
                        if b < a then r := a; a := b; b := r; end if;
                        nxt_a(o) <= clamp(a, -1, 700); nxt_b(o) <= clamp(b, -1, 700);
                        if e_on(o) = '1' and y <= e_hyp(o) then nxt_on(o) <= '1'; else nxt_on(o) <= '0'; end if;
                        p_sub <= 0; p_obj <= p_obj + 1;
                    end if;
                elsif o < NE + NI then
                    -- Abfangrakete: Spur von der Rampe bis zum Kopf
                    if p_sub = 0 then
                        p_prod <= (LAUNCH_Y - y) * i_sl(o - NE);
                        p_sub <= 1;
                    else
                        a := i_bx(o - NE) + fdiv64(p_prod);
                        b := i_bx(o - NE) + fdiv64(p_prod - i_sl(o - NE));
                        if b < a then r := a; a := b; b := r; end if;
                        nxt_a(o) <= clamp(a, -1, 700); nxt_b(o) <= clamp(b, -1, 700);
                        if i_on(o - NE) = '1' and y >= i_hyp(o - NE) and y <= LAUNCH_Y then nxt_on(o) <= '1'; else nxt_on(o) <= '0'; end if;
                        p_sub <= 0; p_obj <= p_obj + 1;
                    end if;
                else
                    -- Explosion: halbe Breite = isqrt(r^2 - dy^2)
                    if p_sub = 0 then
                        dy := abs (y - x_cy(o - NE - NI));
                        r  := x_r(o - NE - NI);
                        if x_on(o - NE - NI) = '1' and dy <= r then
                            p_rem <= r * r - dy * dy;
                            nxt_on(o) <= '1';
                        else
                            p_rem <= 0;
                            nxt_on(o) <= '0';
                        end if;
                        p_sub <= 1;
                    else
                        a := x_cx(o - NE - NI) - ISQRT(p_rem);
                        b := x_cx(o - NE - NI) + ISQRT(p_rem);
                        nxt_a(o) <= a; nxt_b(o) <= b;
                        p_sub <= 0; p_obj <= p_obj + 1;
                    end if;
                end if;
            end if;
            if hcnt = H_TOTAL - 1 then
                cur_a <= nxt_a; cur_b <= nxt_b; cur_on <= nxt_on;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Bildaufbau in zwei Registerstufen: Stufe 1 bestimmt, was an diesem
    -- Pixel liegt (Flags), Stufe 2 waehlt die Farbe. Sync und DE laufen
    -- um dieselbe Stufe verzoegert mit.
    ------------------------------------------------------------------
    P_PIXEL: process(clk)
        variable x, y        : integer range 0 to 1023;
        variable xu, yu      : unsigned(9 downto 0);
        variable col, half : integer;
        variable au          : unsigned(5 downto 0);
        variable in_e, in_i, in_x : boolean;
        variable xk          : integer range 0 to NX - 1;
        variable rr, gg, bb  : std_logic_vector(7 downto 0);
        variable pc          : std_logic_vector(23 downto 0);
        type pal_t is array (0 to 3) of std_logic_vector(23 downto 0);
        constant XPAL : pal_t := (x"FFFFFF", x"FFE040", x"FF50C0", x"60F0FF");
    begin
        if rising_edge(clk) then
            ---------------- Stufe 1 ----------------
            x := hcnt; y := vcnt;
            xu := to_unsigned(x, 10); yu := to_unsigned(y, 10);

            s1_sky_r <= std_logic_vector(to_unsigned(8 + y / 24, 8));
            s1_sky_b <= std_logic_vector(to_unsigned(24 + y / 12, 8));
            s1_star  <= y < 380 and (xu(9 downto 2) xor yu(7 downto 0)) = "01011010" and xu(1 downto 0) = "01";
            s1_star2 <= yu(8) = '1';
            s1_gnd   <= y >= GROUND_Y;
            s1_gline <= y = GROUND_Y;
            s1_gw <= gw_hit; s1_gwc <= gw_eye & gw_head & gw_alt;

            s1_bld <= false; s1_win <= false; s1_rub <= false;
            for c in 0 to 5 loop
                if x >= CITY_X(c) and x < CITY_X(c) + 40 and y < GROUND_Y then
                    col := (x - CITY_X(c)) / 4;
                    if city(c) = '1' then
                        if y >= GROUND_Y - CITY_H(col) then
                            s1_bld <= true;
                            if xu(0) = '0' and (y mod 3) = 0 and y > GROUND_Y - CITY_H(col) + 1 then
                                s1_win <= true;
                            end if;
                        end if;
                    elsif y >= GROUND_Y - 3 then
                        s1_rub <= true;
                    end if;
                end if;
            end loop;

            s1_silo <= false; s1_ammo <= false;
            for s in 0 to 2 loop
                if y >= LAUNCH_Y and y < GROUND_Y then
                    half := 8 + (y - LAUNCH_Y);
                    if x >= SILO_X(s) - half and x <= SILO_X(s) + half then
                        s1_silo <= true;
                    end if;
                end if;
                -- Munition: eine Reihe Striche unter der Rampe, 4 Pixel Raster
                if y >= 447 and y < 452 and x >= SILO_X(s) - 20 and x < SILO_X(s) + 20 then
                    au := to_unsigned(x - (SILO_X(s) - 20), 6);
                    if au(1) = '0' and to_integer(au(5 downto 2)) < ammo(s) then
                        s1_ammo <= true;
                    end if;
                end if;
                -- zweite Reihe, nur mit Cheat
                if y >= 454 and y < 459 and x >= SILO_X(s) - 20 and x < SILO_X(s) + 20 then
                    au := to_unsigned(x - (SILO_X(s) - 20), 6);
                    if au(1) = '0' and to_integer(au(5 downto 2)) + AMMO0 < ammo(s) then
                        s1_ammo <= true;
                    end if;
                end if;
            end loop;

            in_e := false; in_i := false; in_x := false; xk := 0;
            for o in 0 to NO - 1 loop
                if cur_on(o) = '1' and x >= cur_a(o) and x <= cur_b(o) then
                    if o < NE then in_e := true;
                    elsif o < NE + NI then in_i := true;
                    else in_x := true; xk := o - NE - NI;
                    end if;
                end if;
            end loop;
            s1_in_e <= in_e; s1_in_i <= in_i; s1_in_x <= in_x; s1_xk <= xk;

            s1_head <= false; s1_mark <= false;
            for i in 0 to NE - 1 loop
                if e_on(i) = '1' and abs (x - e_hx(i)) <= 1 and abs (y - e_hyp(i)) <= 1 then
                    s1_head <= true;
                end if;
            end loop;
            for i in 0 to NI - 1 loop
                if i_on(i) = '1' and abs (x - i_hx(i)) <= 1 and abs (y - i_hyp(i)) <= 1 then
                    s1_head <= true;
                end if;
                if i_on(i) = '1' and abs (x - i_tx(i)) = abs (y - i_ty(i)) and abs (x - i_tx(i)) <= 3 then
                    s1_mark <= true;
                end if;
            end loop;

            s1_txt  <= txt_pix = '1' or hs_pix = '1' or cr_pix = '1';
            if hs_pix = '1' then s1_col <= hs_col;
            elsif cr_pix = '1' and cr_hl = '1' then s1_col <= x"FFD040";
            else s1_col <= x"FFFFFF"; end if;
            s1_tbox <= txt_box = '1' or hs_box = '1' or cr_box = '1';
            s1_cross <= (mode = M_PLAY or mode = M_DEMO) and ((x = chx and abs (y - chy) <= 6 and abs (y - chy) >= 2) or
                                        (y = chy and abs (x - chx) <= 6 and abs (x - chx) >= 2));

            s1_score <= false; s1_wave <= false;
            if y >= 8 and y < 30 then
                for i in 0 to 5 loop
                    if digit_on(score_bcd(5 - i), x - (16 + i * 18), y - 8, 14, 22, 3) then
                        s1_score <= true;
                    end if;
                end loop;
                if not (pause_tmr /= 0 and hb = '1') then
                    if digit_on(wave / 10, x - 302, y - 8, 14, 22, 3) or digit_on(wave mod 10, x - 320, y - 8, 14, 22, 3) then
                        s1_wave <= true;
                    end if;
                end if;
            end if;

            s1_de <= hcnt < H_VIS and vcnt < V_VIS;
            if hcnt >= H_VIS + H_FP and hcnt < H_VIS + H_FP + H_SYNC then s1_hs <= '0'; else s1_hs <= '1'; end if;
            if vcnt >= V_VIS + V_FP and vcnt < V_VIS + V_FP + V_SYNC then s1_vs <= '0'; else s1_vs <= '1'; end if;

            ---------------- Stufe 2 ----------------
            rr := s1_sky_r; gg := x"06"; bb := s1_sky_b;
            if s1_star then
                if s1_star2 then rr := x"60"; gg := x"60"; bb := x"80"; else rr := x"A0"; gg := x"A0"; bb := x"C0"; end if;
            end if;
            if s1_gnd then rr := x"1C"; gg := x"48"; bb := x"3C"; end if;
            if s1_gline then rr := x"40"; gg := x"80"; bb := x"60"; end if;
            if s1_gw = '1' then
                if s1_gwc(2) = '1' then rr := x"00"; gg := x"00"; bb := x"00";
                elsif s1_gwc(1) = '1' then rr := x"FF"; gg := x"70"; bb := x"50";
                elsif s1_gwc(0) = '1' then rr := x"50"; gg := x"C0"; bb := x"50";
                else rr := x"90"; gg := x"E8"; bb := x"60"; end if;
            end if;
            if s1_bld then rr := x"88"; gg := x"A0"; bb := x"C8"; end if;
            if s1_win then rr := x"FF"; gg := x"E0"; bb := x"70"; end if;
            if s1_rub then rr := x"50"; gg := x"48"; bb := x"48"; end if;
            if s1_silo then rr := x"A8"; gg := x"8C"; bb := x"58"; end if;
            if s1_ammo then rr := x"60"; gg := x"E0"; bb := x"FF"; end if;
            if s1_in_e then rr := x"E8"; gg := x"50"; bb := x"30"; end if;
            if s1_in_i then rr := x"40"; gg := x"D0"; bb := x"F0"; end if;
            if s1_head then rr := x"FF"; gg := x"FF"; bb := x"FF"; end if;
            if s1_mark then rr := x"40"; gg := x"D0"; bb := x"F0"; end if;
            if s1_in_x then
                pc := XPAL((to_integer(fcnt(2 downto 1)) + s1_xk) mod 4);
                rr := pc(23 downto 16); gg := pc(15 downto 8); bb := pc(7 downto 0);
            end if;
            if s1_cross then rr := x"80"; gg := x"FF"; bb := x"80"; end if;
            if s1_score then
                rr := x"E0"; gg := x"E0"; bb := x"F0";
                if cheated = '1' then gg := x"90"; bb := x"30"; end if; -- zaehlt nicht
            end if;
            if s1_wave then rr := x"F0"; gg := x"C0"; bb := x"40"; end if;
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
