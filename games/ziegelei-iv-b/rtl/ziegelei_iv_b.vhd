------------------------------------------------------------------------
-- Ziegelei - Mauerbrecher-Spiel fuer die Suska-IV-B (IV-BH, HDMI)
--
-- Eigenstaendiger Core ohne Suska-IP, Bild 640x480 @ 60 Hz.
-- Ein Schlaeger unten, ein Ball, eine Mauer aus 6 x 12 Steinen.
-- Jeder Stein zaehlt je nach Reihe 6 (oben) bis 1 (unten) Punkte. Ist
-- die Mauer weg, kommt eine neue, und der Ball startet schneller.
-- Alle 12 Steine wird der Ball eine Stufe schneller. Drei Baelle.
--
-- Steuerung (ueber den AVR, IKBD-Protokoll), alles gleichzeitig nutzbar:
--   Tastatur        : Cursor links/rechts oder A / D, Leertaste
--   Joystick        : Joystick 0 oder 1, links/rechts, Feuer
--   Driving Control.: Atari CX20 an Joystick 0 oder 1 (automatisch
--                     erkannt, siehe drive_input.vhd), Knopf = Feuer
--   Feuer/Leertaste : Spiel starten, Ball abschiessen
--
-- Ablauf: Nach dem Einschalten Titelbild ("ZIEGELEI", "PRESS BUTTON TO
-- PLAY"). Feuer startet ein Spiel. Kommt IDLE_SEC Sekunden lang keine
-- Eingabe (im Spiel viermal so lange), spielt der Computer selbst
-- (Demo, mit Ton und mit Fehlern, damit es auch endet). In der Demo startet
-- Feuer ein Spiel, jede andere Eingabe fuehrt zum Titelbild; endet die
-- Demo, kommt ebenfalls das Titelbild. Nach dem letzten Ball "GAME OVER";
-- Feuer wirkt erst nach 3 Sekunden wieder.
--
-- Schalter (CONFIG, '1' = oben):
--   CONFIG(10): '1' = Ton an, '0' = stumm.
--
-- LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller
--       erkannt, LED4 PLL nicht eingerastet.
------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.ziegel_pkg.all;
use work.font_pkg.all;

entity ZIEGELEI_IV_B is
    generic(
        HDMI_FORMAT      : boolean := true; -- IV-BH; false = IV-BV (VGA-DAC)
        INIT_WAIT_FRAMES : integer range 1 to 63 := 30; -- Wartezeit fuer die IKBD-Kommandos
        DRIVE_STEP       : integer range 1 to 32 := 16; -- Pixel je Raststufe des Driving Controllers
        IDLE_SEC         : integer range 1 to 60 := 15; -- ohne Eingabe so lange, dann Demo
        AUTOPLAY         : boolean := false; -- nur Simulation: fehlerfreier Spieler, startet selbst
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
end entity ZIEGELEI_IV_B;

architecture rtl of ZIEGELEI_IV_B is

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
    constant TOP     : integer := 48;   -- Unterkante der oberen Wand
    constant LEFT_X  : integer := 8;    -- Innenkante linke Wand
    constant RIGHT_X : integer := 632;  -- Innenkante rechte Wand
    constant COLS    : integer := 12;
    constant ROWS    : integer := 6;
    constant CW      : integer := 52;   -- Raster eines Steins (50 + 2 Fuge)
    constant CH      : integer := 16;   -- (14 + 2 Fuge)
    constant BRY0    : integer := 96;   -- Oberkante der Mauer
    constant NBRICKS : integer := COLS * ROWS;
    constant PADDLE_Y: integer := 448;
    constant PW      : integer := 64;
    constant PHT     : integer := 8;
    constant PX_MAX  : integer := RIGHT_X - PW;
    constant BS      : integer := 8;    -- Ball
    constant P_SPEED : integer := 8;    -- Schlaeger, Tasten/Joystick, Pixel pro Bild
    constant LIVES0  : integer := 3;
    constant LIVES_C : integer := 9;    -- mit Cheat
    constant LET_LEV : integer := 5;    -- Mauer mit Buchstaben auf den Steinen
    constant LET_ROW : integer := 2;

    -- Anzeige oben: Punkte (4 Ziffern 18x30) links, Mauer-Nummer Mitte, Baelle rechts
    constant SC_X    : integer := 24;
    constant D_Y     : integer := 6;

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

    -- Eingaben
    signal keys      : std_logic_vector(0 to 127);
    signal joy0, joy1 : std_logic_vector(7 downto 0);
    signal rx_strobe : std_logic;
    signal j_left, j_right, j_fire : std_logic;
    signal drv_delta : integer range -32 to 32;
    signal drv_det   : std_logic_vector(0 to 1);

    -- Spielzustand
    type game_t is (G_READY, G_PLAY, G_OVER);
    signal game      : game_t := G_READY;
    signal bricks    : std_logic_vector(0 to NBRICKS - 1) := (others => '1');
    signal left_cnt  : integer range 0 to NBRICKS := NBRICKS;
    signal px        : integer range LEFT_X to PX_MAX := (H_VIS - PW) / 2;
    signal bx        : integer range -16 to 655 := (H_VIS - BS) / 2;
    signal by        : integer range 0 to 511 := PADDLE_Y - BS;
    signal vx        : integer range -7 to 7 := 2;
    signal vy        : integer range -8 to 8 := -4;
    signal speed     : integer range 1 to 8 := 4;
    signal hit_cnt   : integer range 0 to 11 := 0;
    signal lives     : integer range 0 to LIVES_C := LIVES0;
    signal level     : integer range 1 to 9 := 1;
    signal score     : bcd4_t := (others => 0);
    signal fire_old  : std_logic := '0';
    signal lfsr      : std_logic_vector(15 downto 0) := x"ACE1";
    signal auto_off  : integer range -64 to 63 := 0;

    -- Betriebsart: Titelbild, Spiel, Demo, Spielende
    constant M_TITLE : integer := 0;
    constant M_PLAY  : integer := 1;
    constant M_DEMO  : integer := 2;
    constant M_OVER  : integer := 3;
    constant IDLE_FR : integer := IDLE_SEC * 60;
    signal mode      : integer range 0 to 3 := M_TITLE;
    signal idle_cnt  : integer range 0 to 4 * 60 * 60 := 0;
    signal over_cnt  : integer range 0 to 180 := 0;
    signal j_up, j_down : std_logic;

    -- Texte
    signal msg_big, msg_small : integer range 0 to 15 := 0;
    signal txt_pix, txt_box : std_logic;

    -- Bestenliste
    signal hs_check, hs_entry, hs_inv, hs_fire, hs_show : std_logic := '0';
    signal hs_left, hs_right : std_logic;
    signal hs_step   : integer range -3 to 3 := 0;
    signal hs_pix, hs_hl, hs_box : std_logic;
    signal hs_score  : std_logic_vector(23 downto 0);
    signal hs_inv_old : std_logic := '0'; -- im letzten Bild lief die Eingabe
    signal over_tab  : std_logic := '0';  -- nach GAME OVER: Bestenliste zeigen
    signal txt_v     : integer range 0 to 524;
    signal hs_col    : std_logic_vector(23 downto 0);

    -- Cheats, Danksagung, Buchstabensteine
    signal sec_armed, sec_skip, sec_cred, hs_egg : std_logic;
    signal en_code, en_skip, en_cred : std_logic;
    signal armed_old, skip_req, egg_req : std_logic := '0';
    signal cheated   : std_logic := '0';  -- Punkte zaehlen nicht fuer die Bestenliste
    signal cr_pix, cr_hl, cr_box : std_logic;
    constant LET_TXT : string(1 to 12) := " SUSKA.INFO ";
    signal l1_c      : integer range 0 to 63 := 0;
    signal l1_on, let_pix : std_logic := '0';
    signal l1_fx     : integer range 0 to 4 := 0;
    signal l1_fy     : integer range 0 to 6 := 0;

    -- Spielrechnung in zwei Takten (sonst zu lang fuer 25 MHz):
    -- Takt A (frame_tick): Schlaeger, Waende, Steine; Takt B: Punkte, Tempo,
    -- Schlaeger-Abprall, Ballverlust, Mauerwechsel.
    signal phase     : integer range 0 to 2 := 0; -- 1: Steine pruefen, 2: Rest
    signal a_nbx     : integer range -16 to 655 := 0;
    signal a_nby     : integer range -16 to 519 := 0;
    signal a_nvx     : integer range -7 to 7 := 0;
    signal a_nvy     : integer range -8 to 8 := 0;
    signal a_pts     : integer range 0 to 12 := 0;
    signal a_cx, a_cy, a_cd : integer range -1 to 71 := -1;
    signal a_rx, a_ry, a_rd : integer range 0 to 7 := 0;
    signal a_hits    : integer range 0 to 2 := 0;
    signal a_snd_on  : boolean := false;
    signal a_snd_id  : integer range 0 to 15 := 0;

    signal snd_start : std_logic := '0';
    signal snd_id    : integer range 0 to 15 := 0;

    signal hb_cnt    : integer range 0 to 29 := 0;
    signal hb        : std_logic := '0';
    signal act_cnt   : integer range 0 to 7 := 0;

    -- Ziffer als 7-Segment, Groesse w x h, Strichstaerke t. Bits a b c d e f g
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
        if s(6) = '1' and qy < t then return true; end if;                       -- a
        if s(5) = '1' and qx >= w - t and qy <= m1 then return true; end if;     -- b
        if s(4) = '1' and qx >= w - t and qy >= m0 then return true; end if;     -- c
        if s(3) = '1' and qy >= h - t then return true; end if;                  -- d
        if s(2) = '1' and qx < t and qy >= m0 then return true; end if;          -- e
        if s(1) = '1' and qx < t and qy <= m1 then return true; end if;          -- f
        if s(0) = '1' and qy >= m0 and qy <= m1 then return true; end if;        -- g
        return false;
    end function;

    function clamp(v, lo, hi : integer) return integer is
    begin
        if v < lo then return lo; elsif v > hi then return hi; else return v; end if;
    end function;

    -- Spalte zu x (x - LEFT_X) / 52, ohne Divisor: * 1261 / 65536 ist fuer 0..639 exakt
    function col_of(x : integer) return integer is
        variable p : unsigned(20 downto 0);
    begin
        p := to_unsigned(x - LEFT_X, 10) * to_unsigned(1261, 11);
        return to_integer(p(20 downto 16));
    end function;

    subtype coord_t is integer range -64 to 1023;
    subtype cell_t  is integer range -1 to NBRICKS - 1;

    -- Reihe unter y (0..5), Stein-Index unter Punkt (x, y), -1 = keiner
    function row_of(y : coord_t) return integer is
        variable u : unsigned(9 downto 0);
    begin
        if y < BRY0 then return 0; end if;
        u := to_unsigned(y - BRY0, 10);
        return to_integer(u(6 downto 4)); -- / CH (16)
    end function;

    function cell(x, y : coord_t) return cell_t is
    begin
        if x < LEFT_X or x >= RIGHT_X or y < BRY0 or y >= BRY0 + ROWS * CH then
            return -1;
        end if;
        return row_of(y) * COLS + col_of(x);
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
        generic map(INIT_WAIT_FRAMES => INIT_WAIT_FRAMES)
        port map(
            clk => clk, rst => rst, frame_tick => frame_tick,
            rxd => KEYB_RxD, txd => KEYB_TxD,
            keys => keys, joy0 => joy0, joy1 => joy1,
            rx_strobe => rx_strobe, rx_byte => open);

    I_DRIVE: entity work.DRIVE_INPUT
        port map(
            clk => clk, rst => rst, frame_tick => frame_tick, joy0 => joy0, joy1 => joy1,
            up => j_up, down => j_down, left => j_left, right => j_right, fire => j_fire,
            delta => drv_delta, det => drv_det);

    I_SOUND: entity work.ZIEGEL_SOUND
        port map(
            clk => clk, rst => rst, enable => cfg_s2(10), frame_tick => frame_tick,
            snd_start => snd_start, snd_id => snd_id,
            DAC_SCLK => DAC_SCLK, DAC_SDATA => DAC_SDATA, DAC_SYNCn => DAC_SYNCn, DAC_LDACn => DAC_LDACn);

    ------------------------------------------------------------------
    -- Zaehler; frame_tick kommt am Ende der letzten sichtbaren Zeile,
    -- das Spiel rechnet also in der Austastluecke (kein Zerreissen).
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
    -- Spiellogik, einmal pro Bild
    ------------------------------------------------------------------
    P_GAME: process(clk)
        variable go_l, go_r, fire, fire_edge : std_logic;
        variable npx     : integer range -1024 to 2047;
        variable nbx, nby, ex, ey : coord_t;
        variable nvx, nvy, off : integer range -64 to 63;
        variable cx, cy, cd : cell_t;
        variable bv      : std_logic_vector(0 to NBRICKS - 1);
        variable nleft   : integer range 0 to NBRICKS;
        variable pts     : integer range 0 to 12;
        variable hits    : integer range 0 to 2;
        variable sc      : bcd4_t;
        variable carry, t : integer range 0 to 21;
        variable s_on    : boolean;
        variable s_id    : integer range 0 to 15;
        variable nspeed  : integer range 1 to 8;
        variable nhit    : integer range 0 to 13;
        variable any_in, restart : boolean;
        variable mnew    : integer range 0 to 3;
        variable tgt     : integer range -1024 to 2047;

        procedure sound(id : integer) is
        begin
            -- hoehere Nummer hat Vorrang (Stein > Schlaeger > Wand, Verlust/Level ganz oben)
            if not s_on or id > s_id then s_on := true; s_id := id; end if;
        end procedure;

        procedure put_on_paddle(p : integer) is
        begin
            bx <= p + PW / 2 - BS / 2;
            by <= PADDLE_Y - BS;
        end procedure;

        function base_speed(l : integer) return integer is
        begin
            if l + 3 > 7 then return 7; else return l + 3; end if;
        end function;

        procedure new_game(p : integer) is
        begin
            bricks <= (others => '1'); left_cnt <= NBRICKS;
            lives <= LIVES0; level <= 1; score <= (others => 0);
            speed <= base_speed(1); hit_cnt <= 0;
            put_on_paddle(p);
            game <= G_READY;
            cheated <= '0'; skip_req <= '0';
        end procedure;

        -- neue Mauer, naechste Stufe
        procedure next_wall(p : integer) is
        begin
            bricks <= (others => '1'); left_cnt <= NBRICKS;
            if level < 9 then level <= level + 1; end if;
            speed <= base_speed(level + 1); hit_cnt <= 0;
            put_on_paddle(p);
            game <= G_READY;
        end procedure;
    begin
        if rising_edge(clk) then
            lfsr <= lfsr(14 downto 0) & (lfsr(15) xor lfsr(13) xor lfsr(12) xor lfsr(10));
            if rx_strobe = '1' then act_cnt <= 7; end if;
            snd_start <= '0';
            hs_check <= '0'; hs_inv <= '0';
            phase <= 0;
            if sec_skip = '1' then skip_req <= '1'; end if;
            if hs_egg = '1' then egg_req <= '1'; end if;

            if rst = '1' then
                game <= G_READY;
                bricks <= (others => '1'); left_cnt <= NBRICKS;
                px <= (H_VIS - PW) / 2;
                put_on_paddle((H_VIS - PW) / 2);
                vx <= 2; vy <= -4; speed <= base_speed(1); hit_cnt <= 0;
                lives <= LIVES0; level <= 1; score <= (others => 0);
                fire_old <= '0'; hb_cnt <= 0; hb <= '0';
                mode <= M_TITLE; idle_cnt <= 0; over_cnt <= 0; over_tab <= '0'; hs_inv_old <= '0';
                cheated <= '0'; skip_req <= '0'; egg_req <= '0'; armed_old <= '0';
            elsif frame_tick = '1' then
                if hb_cnt = 29 then hb_cnt <= 0; hb <= not hb; else hb_cnt <= hb_cnt + 1; end if;
                if act_cnt /= 0 and rx_strobe = '0' then act_cnt <= act_cnt - 1; end if;
                s_on := false; s_id := 0;
                armed_old <= sec_armed;
                if sec_armed = '1' and armed_old = '0' then sound(14); end if;
                if egg_req = '1' then egg_req <= '0'; sound(10); end if;

                -- Eingaben
                go_l := keys(16#4B#) or keys(16#1E#) or j_left;
                go_r := keys(16#4D#) or keys(16#20#) or j_right;
                fire := keys(16#39#) or j_fire;
                fire_edge := fire and not fire_old;
                fire_old <= fire;

                -- Schlaeger
                -- Drehrichtung auf dem Board geprueft: links drehen = Schlaeger nach links
                npx := px - drv_delta * DRIVE_STEP;
                if go_l = '1' and go_r = '0' then npx := npx - P_SPEED;
                elsif go_r = '1' and go_l = '0' then npx := npx + P_SPEED;
                end if;
                if AUTOPLAY then
                    npx := bx + BS / 2 - PW / 2 + auto_off;
                elsif mode = M_DEMO then
                    -- Demo: folgt dem Ball mit begrenztem Tempo und Zielfehler
                    tgt := bx + BS / 2 - PW / 2 + auto_off;
                    if tgt > px + 7 then npx := px + 7;
                    elsif tgt < px - 7 then npx := px - 7;
                    else npx := tgt;
                    end if;
                end if;
                npx := clamp(npx, LEFT_X, PX_MAX);
                px <= npx;

                -- Betriebsart: Eingaben, Leerlauf, Demo
                any_in := keys /= (keys'range => '0') or j_left = '1' or j_right = '1' or
                          j_up = '1' or j_down = '1' or j_fire = '1' or drv_delta /= 0 or AUTOPLAY;
                if any_in then idle_cnt <= 0;
                elsif idle_cnt < 4 * IDLE_FR then idle_cnt <= idle_cnt + 1;
                end if;
                if over_cnt < 180 then over_cnt <= over_cnt + 1; end if;
                restart := false; mnew := mode;
                hs_inv_old <= hs_entry;
                case mode is
                    when M_TITLE =>
                        if fire_edge = '1' or AUTOPLAY then restart := true; mnew := M_PLAY;
                        elsif idle_cnt >= IDLE_FR then restart := true; mnew := M_DEMO;
                        end if;
                    when M_DEMO =>
                        if fire_edge = '1' then restart := true; mnew := M_PLAY;
                        elsif any_in then restart := true; mnew := M_TITLE;
                        end if;
                    when M_OVER =>
                        -- Punkte pruefen, solange noch GAME OVER steht
                        if over_cnt = 175 and over_tab = '0' and cheated = '0' then hs_check <= '1'; end if;
                        if over_cnt = 179 then over_tab <= '1'; end if;
                        if hs_entry = '1' and over_cnt = 180 then
                            hs_inv <= '1'; hs_fire <= fire_edge;
                        elsif hs_inv_old = '1' and over_cnt = 180 then
                            over_cnt <= 135; -- Eingabe gerade beendet: Feuer kurz sperren
                        elsif fire_edge = '1' and over_cnt = 180 then restart := true; mnew := M_PLAY;
                        elsif idle_cnt >= IDLE_FR and over_cnt = 180 then restart := true; mnew := M_DEMO;
                        end if;
                    when others => -- M_PLAY
                        if idle_cnt >= 4 * IDLE_FR then restart := true; mnew := M_DEMO; end if;
                end case;
                mode <= mnew;
                if restart then
                    new_game(npx);
                    idle_cnt <= 0;
                    if mnew = M_PLAY and sec_armed = '1' then
                        lives <= LIVES_C; cheated <= '1';
                    end if;
                elsif skip_req = '1' and mode = M_PLAY then
                    skip_req <= '0'; cheated <= '1';
                    next_wall(npx); sound(9);
                    restart := true; -- in diesem Bild nichts weiter rechnen
                end if;

                if not restart then
                case game is
                    when G_READY =>
                        -- Ball liegt auf dem Schlaeger
                        put_on_paddle(npx);
                        if (fire_edge = '1' and mode = M_PLAY) or mode = M_DEMO or AUTOPLAY then
                            if lfsr(0) = '1' then vx <= 2; else vx <= -2; end if;
                            vy <= -speed;
                            game <= G_PLAY;
                        end if;

                    when G_OVER =>
                        null;

                    when G_PLAY =>
                        nbx := bx + vx; nby := by + vy;
                        nvx := vx; nvy := vy;

                        -- Waende
                        if nbx < LEFT_X then
                            nbx := LEFT_X; nvx := -vx; sound(1);
                        elsif nbx > RIGHT_X - BS then
                            nbx := RIGHT_X - BS; nvx := -vx; sound(1);
                        end if;
                        if nby < TOP then
                            nby := TOP; nvy := -vy; sound(1);
                        end if;

                        -- Steine: vorderer Rand in x-Richtung, vorderer Rand in y-Richtung,
                        -- dazu die vordere Ecke. Hier nur die Zellen bestimmen, Pruefung im naechsten Takt.
                        if vx > 0 then ex := bx + vx + BS - 1; else ex := bx + vx; end if;
                        if vy > 0 then ey := by + vy + BS - 1; else ey := by + vy; end if;
                        cx := -1;
                        if vx /= 0 then cx := cell(ex, by + BS / 2); end if;
                        cy := cell(bx + BS / 2, ey);
                        cd := -1;
                        if vx /= 0 then cd := cell(ex, ey); end if;
                        a_cx <= cx; a_cy <= cy; a_cd <= cd;
                        a_rx <= row_of(by + BS / 2); a_ry <= row_of(ey); a_rd <= row_of(ey);
                        a_nbx <= nbx; a_nby <= nby; a_nvx <= nvx; a_nvy <= nvy;
                        a_snd_on <= s_on; a_snd_id <= s_id;
                        s_on := false; -- Ton erst am Ende
                        phase <= 1;
                end case;
                end if;

                if s_on then
                    snd_start <= '1'; snd_id <= s_id;
                end if;
            elsif phase = 1 then
                -- Takt 2: Steine pruefen und abraeumen
                s_on := a_snd_on; s_id := a_snd_id;
                nbx := a_nbx; nby := a_nby; nvx := a_nvx; nvy := a_nvy;
                bv := bricks; pts := 0; hits := 0;
                cx := a_cx; cy := a_cy; cd := a_cd;
                if cx >= 0 then if bv(cx) = '0' then cx := -1; end if; end if;
                if cy >= 0 then if bv(cy) = '0' then cy := -1; end if; end if;
                if cd >= 0 then if bv(cd) = '0' or cx >= 0 or cy >= 0 then cd := -1; end if; end if;
                if cy = cx then cy := -1; end if; -- derselbe Stein nur einmal
                if cx >= 0 then
                    bv(cx) := '0'; nvx := -vx; nbx := bx;
                    pts := pts + ROWS - a_rx; hits := hits + 1; sound(2 + a_rx);
                end if;
                if cy >= 0 then
                    bv(cy) := '0'; nvy := -vy; nby := by;
                    pts := pts + ROWS - a_ry; hits := hits + 1; sound(2 + a_ry);
                end if;
                if cd >= 0 then
                    bv(cd) := '0'; nvx := -vx; nvy := -vy; nbx := bx; nby := by;
                    pts := pts + ROWS - a_rd; hits := hits + 1; sound(2 + a_rd);
                end if;
                bricks <= bv;
                a_nbx <= nbx; a_nby <= nby; a_nvx <= nvx; a_nvy <= nvy;
                a_pts <= pts; a_hits <= hits;
                a_snd_on <= s_on; a_snd_id <= s_id;
                phase <= 2;
            elsif phase = 2 then
                -- Takt 3
                s_on := a_snd_on; s_id := a_snd_id;
                nbx := a_nbx; nby := a_nby; nvx := a_nvx; nvy := a_nvy;
                nleft := left_cnt - a_hits;

                -- Punkte (BCD)
                sc := score; carry := a_pts;
                for i in 0 to 3 loop
                    t := sc(i) + carry;
                    if t >= 10 then sc(i) := t - 10; carry := 1; else sc(i) := t; carry := 0; end if;
                end loop;
                score <= sc;

                -- alle 12 Steine eine Stufe schneller
                nspeed := speed; nhit := hit_cnt + a_hits;
                if nhit >= 12 then
                    nhit := nhit - 12;
                    if nspeed < 8 then nspeed := nspeed + 1; end if;
                end if;
                hit_cnt <= nhit; speed <= nspeed;

                -- Schlaeger: Ball kreuzt seine Oberkante von oben
                if nvy > 0 and by + BS <= PADDLE_Y and nby + BS >= PADDLE_Y
                   and nbx + BS > px and nbx < px + PW then
                    nby := PADDLE_Y - BS;
                    off := (nbx + BS / 2) - (px + PW / 2);   -- -35..35
                    nvx := off / 6;                            -- -5..5
                    nvy := -nspeed;
                    sound(0);
                    -- Zielfehler fuer den naechsten Ballwechsel (AUTOPLAY/Demo);
                    -- in der Demo jeder 16. Wechsel so weit daneben, dass der Ball faellt
                    auto_off <= to_integer(signed(lfsr(5 downto 1)));
                    if not AUTOPLAY and lfsr(9 downto 6) = "0000" then
                        if lfsr(10) = '1' then auto_off <= 46; else auto_off <= -46; end if;
                    end if;
                end if;

                left_cnt <= nleft;

                if nleft = 0 then
                    next_wall(px); -- Mauer geraeumt
                    sound(9);
                elsif nby > V_VIS then
                    -- Ball verloren
                    sound(8);
                    if lives = 1 then
                        lives <= 0;
                        if mode = M_DEMO then
                            -- Demo zu Ende: Titelbild
                            mode <= M_TITLE; idle_cnt <= 0;
                            new_game(px);
                        else
                            game <= G_OVER; mode <= M_OVER; over_cnt <= 0; over_tab <= '0';
                        end if;
                    else
                        lives <= lives - 1; game <= G_READY;
                        put_on_paddle(px);
                    end if;
                else
                    bx <= nbx; by <= nby;
                    vx <= clamp(nvx, -7, 7); vy <= clamp(nvy, -8, 8);
                end if;

                if s_on then
                    snd_start <= '1'; snd_id <= s_id;
                end if;
            end if;
        end if;
    end process;

    -- Texte: Titel, Demo, Spielende
    msg_big <= 0 when hs_show = '1' or sec_cred = '1' else
               6 when mode = M_TITLE else
               1 when mode = M_OVER else 0;
    msg_small <= 0 when sec_cred = '1' else
                 2 when (mode = M_TITLE or mode = M_DEMO or (mode = M_OVER and over_cnt = 180 and hs_entry = '0')) and hb = '0' else 0;

    ------------------------------------------------------------------
    -- Bestenliste: im Titelbild nach der halben Leerlaufzeit und nach
    -- GAME OVER; Datei ZIEGELEI.HIG auf der SD-Karte
    ------------------------------------------------------------------
    hs_show <= '1' when (mode = M_TITLE and idle_cnt >= IDLE_FR / 2 and sec_cred = '0') or (mode = M_OVER and over_tab = '1') else '0';
    -- Ziegelei zaehlt nur vier Stellen
    hs_score(23 downto 16) <= x"00";
    G_HS_SCORE: for i in 0 to 3 generate
        hs_score(4 * i + 3 downto 4 * i) <= std_logic_vector(to_unsigned(score(i), 4));
    end generate;

    -- unter der Bestenliste steht PRESS BUTTON TO PLAY 32 Zeilen hoeher
    txt_v <= vcnt + 32 when hs_show = '1' and vcnt < 480 else vcnt;

    hs_left  <= keys(16#4B#) or keys(16#1E#) or j_left;
    hs_right <= keys(16#4D#) or keys(16#20#) or j_right;

    I_HS_STEP: entity work.HS_STEP
        port map(clk => clk, rst => rst, tick => frame_tick, left => hs_left, right => hs_right, delta => drv_delta,
                 step => hs_step);

    I_HISCORE: entity work.HISCORE
        generic map(FILE_NAME => "ZIEGELEIHIG", TITLE => "ZIEGELEI", ENTRY_SEC => 2 * IDLE_SEC, PWR_WAIT => SD_PWR_WAIT)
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

    ------------------------------------------------------------------
    -- Buchstaben auf den Steinen der Mauer LET_LEV, zwei Takte im Voraus,
    -- Schrift 10 x 14 in der Mitte des Steins
    ------------------------------------------------------------------
    P_LETTER: process(clk)
        variable x, col, ix, iy : integer range -1024 to 1023;
    begin
        if rising_edge(clk) then
            x := hcnt + 2;
            l1_on <= '0'; l1_c <= 0; l1_fx <= 0; l1_fy <= 0;
            iy := vcnt - (BRY0 + LET_ROW * CH);
            if level = LET_LEV and x >= LEFT_X and x < RIGHT_X and iy >= 0 and iy < 14 then
                col := col_of(x);
                ix  := x - LEFT_X - col * CW - 20;
                if ix >= 0 and ix < 10 then
                    l1_on <= '1'; l1_fx <= ix / 2; l1_fy <= iy / 2;
                    l1_c <= fcode(LET_TXT(col + 1));
                end if;
            end if;
            let_pix <= l1_on and FONT(l1_c)(l1_fy)(4 - l1_fx);
        end if;
    end process;

    I_TEXT: entity work.TEXT_OVERLAY
        generic map(Y_BIG => 240, Y_SMALL => 320)
        port map(clk => clk, hcnt => hcnt, vcnt => txt_v, msg_big => msg_big, msg_small => msg_small,
                 pix => txt_pix, box => txt_box);

    LED1 <= hb;
    LED2 <= '1' when act_cnt /= 0 else '0';
    LED3 <= drv_det(0) or drv_det(1);
    LED4 <= not locked;

    ------------------------------------------------------------------
    -- Bildaufbau, eine Registerstufe
    ------------------------------------------------------------------
    P_PIXEL: process(clk)
        variable x, y        : integer range 0 to 1023;
        variable rr, gg, bb  : std_logic_vector(7 downto 0);
        variable de          : std_logic;
        variable row, col, ix, iy : integer;
        variable show_sc     : boolean;
        type rgb_t is array (0 to ROWS - 1) of std_logic_vector(23 downto 0);
        constant ROW_RGB : rgb_t := (x"E04080", x"C060E0", x"6070F0", x"30B0E0", x"30C0A0", x"90D040");
    begin
        if rising_edge(clk) then
            x := hcnt; y := vcnt;
            -- Hintergrund: dunkles Blau
            rr := x"0A"; gg := x"10"; bb := x"20";

            -- Waende (Stahlgrau)
            if (y >= TOP - 8 and y < TOP) or ((x < LEFT_X or x >= RIGHT_X) and y >= TOP - 8) then
                rr := x"80"; gg := x"90"; bb := x"A0";
            end if;

            -- Mauer
            if x >= LEFT_X and x < RIGHT_X and y >= BRY0 and y < BRY0 + ROWS * CH then
                row := (y - BRY0) / CH;
                col := col_of(x);
                ix  := x - LEFT_X - col * CW;
                iy  := (y - BRY0) - row * CH;
                if bricks(row * COLS + col) = '1' and ix < CW - 2 and iy < CH - 2 then
                    rr := ROW_RGB(row)(23 downto 16); gg := ROW_RGB(row)(15 downto 8); bb := ROW_RGB(row)(7 downto 0);
                    if iy = 0 then -- heller Rand oben
                        rr := rr or x"40"; gg := gg or x"40"; bb := bb or x"40";
                    elsif iy = CH - 3 then -- dunkler Rand unten
                        rr := '0' & rr(7 downto 1); gg := '0' & gg(7 downto 1); bb := '0' & bb(7 downto 1);
                    end if;
                    if let_pix = '1' then rr := x"FF"; gg := x"FF"; bb := x"FF"; end if;
                end if;
            end if;

            -- Punkte, 4 Ziffern; nach Spielende blinken sie
            show_sc := not (game = G_OVER and hb = '1');
            if show_sc and y >= D_Y and y < D_Y + 30 then
                for i in 0 to 3 loop
                    if digit_on(score(3 - i), x - (SC_X + i * 24), y - D_Y, 18, 30, 4) then
                        rr := x"E0"; gg := x"E0"; bb := x"E0";
                        if cheated = '1' then gg := x"90"; bb := x"30"; end if; -- zaehlt nicht
                    end if;
                end loop;
            end if;

            -- Mauer-Nummer in der Mitte (Gelb)
            if digit_on(level, x - 311, y - D_Y, 18, 30, 4) then
                rr := x"F0"; gg := x"C0"; bb := x"40";
            end if;

            -- verbleibende Baelle rechts oben als kleine Quadrate
            for i in 0 to LIVES_C - 1 loop
                if i < lives and x >= 600 - i * 20 and x < 608 - i * 20 and y >= 17 and y < 25 then
                    rr := x"FF"; gg := x"FF"; bb := x"FF";
                end if;
            end loop;

            -- Schlaeger (Bernstein)
            if x >= px and x < px + PW and y >= PADDLE_Y and y < PADDLE_Y + PHT then
                rr := x"F0"; gg := x"B0"; bb := x"40";
                if y = PADDLE_Y then rr := x"FF"; gg := x"E0"; bb := x"A0"; end if;
            end if;

            -- Ball (weiss); nach Spielende nicht
            if game /= G_OVER and x >= bx and x < bx + BS and y >= by and y < by + BS then
                rr := x"FF"; gg := x"FF"; bb := x"FF";
            end if;

            -- Text: Hintergrund abdunkeln, Schrift weiss
            if txt_box = '1' or hs_box = '1' or cr_box = '1' then
                rr := "00" & rr(7 downto 2); gg := "00" & gg(7 downto 2); bb := "00" & bb(7 downto 2);
            end if;
            if hs_pix = '1' then
                rr := hs_col(23 downto 16); gg := hs_col(15 downto 8); bb := hs_col(7 downto 0);
            elsif txt_pix = '1' or cr_pix = '1' then
                rr := x"FF"; gg := x"FF"; bb := x"FF";
                if cr_pix = '1' and cr_hl = '1' then gg := x"D0"; bb := x"40"; end if;
            end if;

            if hcnt < H_VIS and vcnt < V_VIS then
                de := '1';
            else
                rr := x"00"; gg := x"00"; bb := x"00"; de := '0';
            end if;

            if HDMI_FORMAT then
                V_R <= "00" & rr; V_G <= "00" & gg; V_B <= de & '0' & bb;
            else
                V_R <= rr & "00"; V_G <= gg & "00"; V_B <= bb & "00";
            end if;

            if hcnt >= H_VIS + H_FP and hcnt < H_VIS + H_FP + H_SYNC then V_HSYNC <= '0'; else V_HSYNC <= '1'; end if;
            if vcnt >= V_VIS + V_FP and vcnt < V_VIS + V_FP + V_SYNC then V_VSYNC <= '0'; else V_VSYNC <= '1'; end if;
        end if;
    end process;

end architecture rtl;
