------------------------------------------------------------------------
-- Pong fuer die Suska-IV-B (IV-BH, HDMI)
--
-- Eigenstaendiger Core ohne Suska-IP, Bild 640x480 @ 60 Hz.
--
-- Einzelspieler: links spielt der Computer, rechts der Mensch.
-- Der Computer zielt bei jedem Ballwechsel zufaellig etwas daneben und
-- reagiert erst, wenn der Ball fast an der Mitte ist (AI_ERR_MAX,
-- AI_REACT_X), sonst waere er nicht zu schlagen.
--
-- Steuerung (ueber den AVR, IKBD-Protokoll), alles gleichzeitig nutzbar:
--   Tastatur        : Cursor hoch/runter oder W / S
--   Joystick        : Joystick 0 oder 1, hoch/runter
--   Driving Control.: Atari CX20 an Joystick 0 oder 1. Er liefert auf
--                     hoch/runter einen 2-Bit-Gray-Code. Erkannt wird er
--                     automatisch, sobald beide Bits gleichzeitig gesetzt
--                     sind (das kann ein Joystick nicht); ab dann zaehlt
--                     an diesem Port nur noch die Drehung. Reset setzt die
--                     Erkennung zurueck.
--   Start           : Leertaste oder Feuerknopf
--
-- Ablauf: Nach dem Einschalten Titelbild ("PONG", "PRESS BUTTON TO
-- PLAY"). Start beginnt ein Spiel. Kommt IDLE_SEC Sekunden lang keine
-- Eingabe (im Spiel viermal so lange), spielt der Computer auf beiden
-- Seiten (Demo, mit Ton). Start in der Demo beginnt ein Spiel, jede
-- andere Eingabe fuehrt zum Titelbild. Am Ende "GAME OVER" mit
-- "YOU WIN" / "YOU LOSE"; Start wirkt dort erst nach 3 Sekunden.
--
-- Schalter (CONFIG, '1' = oben):
--   CONFIG(10): '1' = Ton an, '0' = stumm.
--
-- Ton ueber den Audio-DAC (AD5302): Schlaeger 480 Hz, Bande 240 Hz,
-- Punkt 160 Hz (siehe pong_sound.vhd).
--   RESET_COREn / RESETn: Neustart.
--
-- Wer zuerst 9 Punkte hat, gewinnt. Danach blinkt sein Punktestand.
--
-- LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller
--       erkannt, LED4 PLL nicht eingerastet.
------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity PONG_IV_B is
    generic(
        HDMI_FORMAT      : boolean := true; -- IV-BH; false = IV-BV (VGA-DAC)
        INIT_WAIT_FRAMES : integer range 1 to 63 := 30; -- Wartezeit fuer die IKBD-Kommandos
        SERVE_FRAMES     : integer range 1 to 63 := 60; -- Pause vor dem Aufschlag (60 = 1 s)
        DRIVE_STEP       : integer range 1 to 32 := 12; -- Pixel je Gray-Code-Schritt des Driving Controllers
        -- Computergegner: zielt pro Ballwechsel um bis zu +-AI_ERR_MAX Pixel daneben (ab 38 verfehlt er
        -- den Ball) und reagiert erst, wenn der Ball links von AI_REACT_X ist.
        AI_ERR_MAX       : integer range 0 to 63 := 48;
        AI_REACT_X       : integer range 0 to 640 := 400;
        IDLE_SEC         : integer range 1 to 60 := 15; -- ohne Eingabe nach so vielen Sekunden Demo
        SIM_FAST_TICK    : boolean := false -- nur Simulation: Spieltakt pro Zeile statt pro Bild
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

        LED1        : out std_logic;
        LED2        : out std_logic;
        LED3        : out std_logic;
        LED4        : out std_logic
    );
end entity PONG_IV_B;

architecture rtl of PONG_IV_B is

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
    constant WALL    : integer := 8;    -- Bande oben und unten
    constant PW      : integer := 10;   -- Schlaegerbreite
    constant PH      : integer := 64;   -- Schlaegerhoehe
    constant LPX     : integer := 20;   -- linker Schlaeger, linke Kante
    constant RPX     : integer := 610;  -- rechter Schlaeger, linke Kante
    constant BS      : integer := 10;   -- Ballgroesse
    constant P_SPEED : integer := 6;    -- Spieler, Pixel pro Bild
    constant AI_SPEED: integer := 4;    -- Computer, Pixel pro Bild
    constant MAX_VX  : integer := 9;
    constant WIN     : integer := 9;
    constant PY_MIN  : integer := WALL;
    constant PY_MAX  : integer := V_VIS - WALL - PH;
    constant BY_MIN  : integer := WALL;
    constant BY_MAX  : integer := V_VIS - WALL - BS;

    -- Punkte: 7-Segment-Ziffern 30x50
    constant DL_X    : integer := 250;
    constant DR_X    : integer := 360;
    constant D_Y     : integer := 24;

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
    signal k_w, k_s, k_up, k_down, k_space : std_logic;
    signal joy0, joy1 : std_logic_vector(7 downto 0);
    signal rx_strobe : std_logic;

    -- Driving Controller: Gray-Code-Stand und Erkennung je Joystick-Port
    type gray_t is array (0 to 1) of std_logic_vector(1 downto 0);
    signal gray_old  : gray_t := (others => "00");
    signal drv_det   : std_logic_vector(0 to 1) := "00";
    signal drv_acc   : integer range -32 to 32 := 0; -- Schritte seit dem letzten Bild

    -- Spielzustand
    type game_t is (G_WAIT, G_SERVE, G_PLAY);
    type mode_t is (M_TITLE, M_PLAY, M_DEMO, M_OVER);
    signal mode      : mode_t := M_TITLE;
    constant IDLE_F  : integer := IDLE_SEC * 60;
    constant OVER_LOCK : integer := 180; -- 3 s, in denen Start bei GAME OVER nicht wirkt
    signal idle      : integer range 0 to 4 * 60 * 60 := 0; -- Bilder seit der letzten Eingabe
    signal over_cnt  : integer range 0 to OVER_LOCK := 0;
    signal ai_miss_r : integer range -64 to 63 := 0; -- Zielfehler des Computers rechts (Demo)
    signal demo      : std_logic; -- Demo laeuft (fuer die Testbench)
    signal txt_pix, txt_box : std_logic;
    signal msg_big, msg_small : integer range 0 to 15 := 0;
    signal game      : game_t := G_WAIT;
    signal ly, ry    : integer range PY_MIN to PY_MAX := (V_VIS - PH) / 2;
    signal bx        : integer range -32 to 703 := (H_VIS - BS) / 2;
    signal by        : integer range BY_MIN to BY_MAX := (V_VIS - BS) / 2;
    signal vx        : integer range -MAX_VX to MAX_VX := 4;
    signal vy        : integer range -7 to 7 := 2;
    signal score_l   : integer range 0 to 9 := 0;
    signal score_r   : integer range 0 to 9 := 0;
    signal serve_cnt : integer range 0 to 63 := 0;
    signal lfsr      : std_logic_vector(15 downto 0) := x"ACE1";
    signal start_old : std_logic := '0';
    signal ai_miss    : integer range -64 to 63 := 0; -- Zielfehler des Computers fuer diesen Ballwechsel

    -- Danksagung und Cheat (langer Schlaeger)
    constant PH_C    : integer := 112;
    signal rph       : integer range PH to PH_C := PH; -- Hoehe des rechten Schlaegers
    signal sec_armed, sec_cred, armed_old : std_logic := '0';
    signal en_code, en_cred : std_logic;
    signal j_up, j_down, j_left, j_right : std_logic;
    signal cr_pix, cr_hl, cr_box : std_logic;
    signal snd_win, snd_code : std_logic := '0';

    -- Ton-Ereignisse (je ein Takt)
    signal snd_paddle, snd_wall, snd_score : std_logic := '0';

    signal hb_cnt    : integer range 0 to 29 := 0;
    signal hb        : std_logic := '0';
    signal act_cnt   : integer range 0 to 7 := 0;

    -- Ziffer als 7-Segment: Bits a b c d e f g
    type seg_rom_t is array(0 to 9) of std_logic_vector(6 downto 0);
    constant SEGS : seg_rom_t := (
        "1111110", "0110000", "1101101", "1111001", "0110011",
        "1011011", "1011111", "1110000", "1111111", "1111011");

    function digit_on(d : integer range 0 to 9; px, py : integer) return boolean is
        variable s : std_logic_vector(6 downto 0);
    begin
        if px < 0 or px > 29 or py < 0 or py > 49 then
            return false;
        end if;
        s := SEGS(d);
        if s(6) = '1' and py <= 5 then return true; end if;                          -- a
        if s(5) = '1' and px >= 24 and py <= 27 then return true; end if;            -- b
        if s(4) = '1' and px >= 24 and py >= 22 then return true; end if;            -- c
        if s(3) = '1' and py >= 44 then return true; end if;                         -- d
        if s(2) = '1' and px <= 5 and py >= 22 then return true; end if;             -- e
        if s(1) = '1' and px <= 5 and py <= 27 then return true; end if;             -- f
        if s(0) = '1' and py >= 22 and py <= 27 then return true; end if;            -- g
        return false;
    end function;

    function clamp(v, lo, hi : integer) return integer is
    begin
        if v < lo then return lo; elsif v > hi then return hi; else return v; end if;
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

    rst     <= not locked or not rstc_s(1) or not rsts_s(1);


    I_IKBD: entity work.IKBD
        generic map(INIT_WAIT_FRAMES => INIT_WAIT_FRAMES)
        port map(
            clk => clk, rst => rst, frame_tick => frame_tick,
            rxd => KEYB_RxD, txd => KEYB_TxD,
            keys => keys,
            joy0 => joy0, joy1 => joy1,
            rx_strobe => rx_strobe, rx_byte => open);

    k_w <= keys(16#11#); k_s <= keys(16#1F#); k_up <= keys(16#48#); k_down <= keys(16#50#); k_space <= keys(16#39#);

    demo <= '1' when mode = M_DEMO else '0';

    I_TEXT: entity work.TEXT_OVERLAY
        port map(clk => clk, hcnt => hcnt, vcnt => vcnt, msg_big => msg_big, msg_small => msg_small,
                 pix => txt_pix, box => txt_box);

    I_SOUND: entity work.PONG_SOUND
        port map(
            clk => clk, rst => rst, enable => cfg_s2(10), frame_tick => frame_tick,
            snd_paddle => snd_paddle, snd_wall => snd_wall, snd_score => snd_score,
            snd_win => snd_win, snd_code => snd_code,
            DAC_SCLK => DAC_SCLK, DAC_SDATA => DAC_SDATA, DAC_SYNCn => DAC_SYNCn, DAC_LDACn => DAC_LDACn);

    ------------------------------------------------------------------
    -- Zaehler; frame_tick kommt am Ende der letzten sichtbaren Zeile,
    -- das Spiel rechnet also in der Austastluecke (kein Zerreissen).
    ------------------------------------------------------------------
    P_TIMING: process(clk)
    begin
        if rising_edge(clk) then
            frame_tick <= '0';
            if locked = '0' then -- Bild laeuft auch waehrend RESETn weiter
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
        variable r_up, r_dn, start : std_logic;
        variable g_new   : std_logic_vector(1 downto 0);
        variable p_old, p_new, step : integer range 0 to 3;
        variable acc     : integer range -34 to 34;
        variable ny      : integer;
        variable nbx, nby, nvx, nvy, d : integer;
        variable target : integer;
        variable act, st_edge : boolean;

        -- neues Spiel beginnen, als Mensch (M_PLAY) oder als Demo (M_DEMO)
        procedure new_match(m : mode_t) is
        begin
            score_l <= 0; score_r <= 0;
            bx <= (H_VIS - BS) / 2; by <= (V_VIS - BS) / 2;
            vx <= 4;
            serve_cnt <= 0;
            game <= G_SERVE;
            mode <= m; rph <= PH;
            if m = M_PLAY and sec_armed = '1' then rph <= PH_C; end if;
        end procedure;

        -- zurueck zum Titelbild
        procedure to_title is
        begin
            score_l <= 0; score_r <= 0;
            bx <= (H_VIS - BS) / 2; by <= (V_VIS - BS) / 2;
            vx <= 4;
            game <= G_WAIT;
            mode <= M_TITLE; rph <= PH;
            idle <= 0; -- Titelbild bleibt wieder IDLE_SEC stehen
        end procedure;
    begin
        if rising_edge(clk) then
            lfsr <= lfsr(14 downto 0) & (lfsr(15) xor lfsr(13) xor lfsr(12) xor lfsr(10));

            if rx_strobe = '1' then act_cnt <= 7; end if;
            snd_paddle <= '0'; snd_wall <= '0'; snd_score <= '0';
            snd_win <= '0'; snd_code <= '0';
            armed_old <= sec_armed;
            if sec_armed = '1' and armed_old = '0' then snd_code <= '1'; end if;

            -- Driving Controller: jede Aenderung der Bits hoch/runter auswerten.
            -- Gray-Folge 00 -> 01 -> 11 -> 10 -> 00 ist eine Drehrichtung.
            acc := drv_acc;
            for i in 0 to 1 loop
                if i = 0 then g_new := joy0(1 downto 0); else g_new := joy1(1 downto 0); end if;
                if g_new /= gray_old(i) then
                    if g_new = "11" then drv_det(i) <= '1'; end if;
                    case gray_old(i) is when "00" => p_old := 0; when "01" => p_old := 1; when "11" => p_old := 2; when others => p_old := 3; end case;
                    case g_new       is when "00" => p_new := 0; when "01" => p_new := 1; when "11" => p_new := 2; when others => p_new := 3; end case;
                    step := (p_new - p_old) mod 4;
                    if (drv_det(i) = '1' or g_new = "11") then
                        if step = 1 and acc < 32 then acc := acc + 1;
                        elsif step = 3 and acc > -32 then acc := acc - 1;
                        end if; -- step 2: Schritt verpasst, Richtung unklar
                    end if;
                    gray_old(i) <= g_new;
                end if;
            end loop;
            drv_acc <= acc;

            if rst = '1' then
                drv_det <= "00"; drv_acc <= 0;
                game <= G_WAIT; mode <= M_TITLE; idle <= 0; over_cnt <= 0; rph <= PH;
                ly <= (V_VIS - PH) / 2; ry <= (V_VIS - PH) / 2;
                bx <= (H_VIS - BS) / 2; by <= (V_VIS - BS) / 2;
                vx <= 4; vy <= 2;
                score_l <= 0; score_r <= 0;
                serve_cnt <= 0; start_old <= '0';
                hb_cnt <= 0; hb <= '0';
            elsif frame_tick = '1' then
                -- Herzschlag und Aktivitaets-LED
                if hb_cnt = 29 then hb_cnt <= 0; hb <= not hb; else hb_cnt <= hb_cnt + 1; end if;
                if act_cnt /= 0 and rx_strobe = '0' then act_cnt <= act_cnt - 1; end if;

                -- Eingaben zusammenfassen (Mensch rechts)
                r_up  := k_up or k_w;
                r_dn  := k_down or k_s;
                if drv_det(0) = '0' then r_up := r_up or joy0(0); r_dn := r_dn or joy0(1); end if;
                if drv_det(1) = '0' then r_up := r_up or joy1(0); r_dn := r_dn or joy1(1); end if;
                start := k_space or joy0(7) or joy1(7);
                start_old <= start;
                st_edge := start = '1' and start_old = '0';
                -- jede Eingabe des Spielers (beim Driving Controller nur Drehen und Knopf)
                act := r_up = '1' or r_dn = '1' or start = '1' or acc /= 0;
                if act then
                    idle <= 0;
                elsif idle < 4 * IDLE_F then
                    idle <= idle + 1;
                end if;

                -- linker Schlaeger: Computer, folgt dem Ball, wenn er kommt
                if vx < 0 and bx < AI_REACT_X then
                    target := by + BS / 2 - PH / 2 + ai_miss;
                elsif vx < 0 then
                    target := ly; -- noch keine Reaktion
                else
                    target := (V_VIS - PH) / 2;
                end if;
                if ly < target - AI_SPEED then
                    ly <= clamp(ly + AI_SPEED, PY_MIN, PY_MAX);
                elsif ly > target + AI_SPEED then
                    ly <= clamp(ly - AI_SPEED, PY_MIN, PY_MAX);
                end if;

                -- rechter Schlaeger: Mensch (Tasten/Joystick plus Driving Controller),
                -- in der Demo ein zweiter Computer, gespiegelt
                if mode = M_DEMO then
                    if vx > 0 and bx > H_VIS - AI_REACT_X then
                        target := by + BS / 2 - PH / 2 + ai_miss_r;
                    elsif vx > 0 then
                        target := ry;
                    else
                        target := (V_VIS - PH) / 2;
                    end if;
                    if ry < target - AI_SPEED then
                        ry <= clamp(ry + AI_SPEED, PY_MIN, PY_MAX);
                    elsif ry > target + AI_SPEED then
                        ry <= clamp(ry - AI_SPEED, PY_MIN, PY_MAX);
                    end if;
                else
                    ny := ry + acc * DRIVE_STEP;
                    if r_up = '1' and r_dn = '0' then
                        ny := ny - P_SPEED;
                    elsif r_dn = '1' and r_up = '0' then
                        ny := ny + P_SPEED;
                    end if;
                    ry <= clamp(ny, PY_MIN, V_VIS - WALL - rph);
                end if;
                drv_acc <= 0;

                case game is
                    when G_WAIT =>
                        null;

                    when G_SERVE =>
                        -- 1 s Pause, Ball in der Mitte
                        if serve_cnt = SERVE_FRAMES - 1 then
                            serve_cnt <= 0;
                            -- zufaellige Steigung -3..3, nie ganz waagerecht
                            nvy := to_integer(unsigned(lfsr(2 downto 0))) - 3;
                            if nvy = 0 or nvy > 3 then nvy := 2; end if;
                            vy <= nvy;
                            ai_miss <= (to_integer(unsigned(lfsr(11 downto 6))) - 32) * AI_ERR_MAX / 32;
                            ai_miss_r <= (to_integer(unsigned(lfsr(15 downto 10))) - 32) * AI_ERR_MAX / 32;
                            game <= G_PLAY;
                        else
                            serve_cnt <= serve_cnt + 1;
                        end if;

                    when G_PLAY =>
                        nbx := bx + vx;
                        nby := by + vy;
                        nvx := vx;
                        nvy := vy;

                        -- Banden
                        if nby <= BY_MIN then
                            nby := BY_MIN; nvy := -vy; snd_wall <= '1';
                        elsif nby >= BY_MAX then
                            nby := BY_MAX; nvy := -vy; snd_wall <= '1';
                        end if;

                        -- linker Schlaeger
                        if vx < 0 and nbx <= LPX + PW and nbx + BS >= LPX
                           and nby + BS > ly and nby < ly + PH then
                            nbx := LPX + PW;
                            nvx := -vx;
                            snd_paddle <= '1';
                            ai_miss_r <= (to_integer(unsigned(lfsr(15 downto 10))) - 32) * AI_ERR_MAX / 32;
                            if nvx < MAX_VX then nvx := nvx + 1; end if;
                            d := (nby + BS / 2) - (ly + PH / 2);   -- -37..37
                            nvy := d / 8;                          -- -4..4
                        end if;

                        -- rechter Schlaeger
                        if vx > 0 and nbx + BS >= RPX and nbx <= RPX + PW
                           and nby + BS > ry and nby < ry + rph then
                            nbx := RPX - BS;
                            nvx := -vx;
                            snd_paddle <= '1';
                            ai_miss <= (to_integer(unsigned(lfsr(11 downto 6))) - 32) * AI_ERR_MAX / 32;
                            if nvx > -MAX_VX then nvx := nvx - 1; end if;
                            d := (nby + BS / 2) - (ry + rph / 2);
                            nvy := d / 8;
                        end if;

                        if nbx < -BS then
                            -- Punkt fuer rechts, Aufschlag zum Verlierer (links)
                            snd_score <= '1';
                            bx <= (H_VIS - BS) / 2; by <= (V_VIS - BS) / 2; vx <= -4;
                            if score_r = WIN - 1 then
                                score_r <= WIN; game <= G_WAIT;
                                -- 9:0 ohne Hilfe: Siegesmelodie
                                if mode = M_PLAY and score_l = 0 and rph = PH then snd_win <= '1'; end if;
                                if mode = M_DEMO then to_title; else mode <= M_OVER; over_cnt <= 0; end if;
                            else
                                score_r <= score_r + 1; game <= G_SERVE;
                            end if;
                        elsif nbx > H_VIS then
                            snd_score <= '1';
                            bx <= (H_VIS - BS) / 2; by <= (V_VIS - BS) / 2; vx <= 4;
                            if score_l = WIN - 1 then
                                score_l <= WIN; game <= G_WAIT;
                                if mode = M_DEMO then to_title; else mode <= M_OVER; over_cnt <= 0; end if;
                            else
                                score_l <= score_l + 1; game <= G_SERVE;
                            end if;
                        else
                            bx <= nbx; by <= clamp(nby, BY_MIN, BY_MAX);
                            vx <= nvx; vy <= clamp(nvy, -7, 7);
                        end if;
                end case;

                -- Titel, Demo, Spiel, Game Over
                case mode is
                    when M_TITLE =>
                        if st_edge then new_match(M_PLAY); idle <= 0;
                        elsif idle >= IDLE_F then new_match(M_DEMO);
                        end if;
                    when M_PLAY =>
                        if idle >= 4 * IDLE_F then new_match(M_DEMO); end if;
                    when M_DEMO =>
                        if st_edge then new_match(M_PLAY); idle <= 0;
                        elsif act and start = '0' then to_title;
                        end if;
                    when M_OVER =>
                        if over_cnt < OVER_LOCK then
                            over_cnt <= over_cnt + 1;
                        elsif st_edge then new_match(M_PLAY); idle <= 0;
                        elsif idle >= IDLE_F then new_match(M_DEMO);
                        end if;
                end case;
            end if;
        end if;
    end process;

    -- Meldungen: Titel, Demo, Game Over
    P_MSG: process(clk)
    begin
        if rising_edge(clk) then
            msg_big <= 0; msg_small <= 0;
            case mode is
                when M_TITLE =>
                    msg_big <= 5; -- PONG
                    if hb = '0' then msg_small <= 2; end if;
                when M_DEMO =>
                    if hb = '0' then msg_small <= 2; end if;
                when M_OVER =>
                    msg_big <= 1; -- GAME OVER
                    if over_cnt < OVER_LOCK then
                        if score_r = WIN then msg_small <= 3; else msg_small <= 4; end if;
                    elsif hb = '0' then
                        msg_small <= 2;
                    end if;
                when others =>
                    null;
            end case;
            if sec_cred = '1' then msg_big <= 0; msg_small <= 0; end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Cheat und Danksagung
    ------------------------------------------------------------------
    j_up    <= (joy0(0) and not drv_det(0)) or (joy1(0) and not drv_det(1));
    j_down  <= (joy0(1) and not drv_det(0)) or (joy1(1) and not drv_det(1));
    j_left  <= joy0(2) or joy1(2);
    j_right <= joy0(3) or joy1(3);
    en_code <= '1' when mode = M_TITLE or mode = M_DEMO else '0';
    en_cred <= '1' when mode = M_TITLE else '0';

    I_SECRETS: entity work.SECRETS
        port map(clk => clk, rst => rst, tick => frame_tick, keys => keys,
                 up => j_up, down => j_down, left => j_left, right => j_right,
                 en_code => en_code, en_skip => '0', en_credits => en_cred,
                 armed => sec_armed, skip => open, credits => sec_cred);

    I_CREDITS: entity work.CREDITS
        port map(clk => clk, hcnt => hcnt, vcnt => vcnt, show => sec_cred,
                 pix => cr_pix, hl => cr_hl, box => cr_box);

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
        variable yu          : unsigned(9 downto 0);
        variable show_l, show_r : boolean;
    begin
        if rising_edge(clk) then
            x := hcnt; y := vcnt;
            yu := to_unsigned(vcnt, 10);
            rr := x"00"; gg := x"00"; bb := x"00";

            -- Mittellinie, gestrichelt
            if x >= 318 and x <= 321 and yu(4) = '0' then
                rr := x"60"; gg := x"60"; bb := x"60";
            end if;

            -- Punktestand; der Gewinner blinkt
            show_l := not (mode = M_OVER and score_l = WIN and hb = '1');
            show_r := not (mode = M_OVER and score_r = WIN and hb = '1');
            if (show_l and digit_on(score_l, x - DL_X, y - D_Y)) or
               (show_r and digit_on(score_r, x - DR_X, y - D_Y)) then
                rr := x"C0"; gg := x"C0"; bb := x"C0";
            end if;

            -- Banden
            if y < WALL or y >= V_VIS - WALL then
                rr := x"FF"; gg := x"FF"; bb := x"FF";
            end if;

            -- Schlaeger
            if (x >= LPX and x < LPX + PW and y >= ly and y < ly + PH) or
               (x >= RPX and x < RPX + PW and y >= ry and y < ry + rph) then
                rr := x"FF"; gg := x"FF"; bb := x"FF";
            end if;

            -- Ball (gelb); im Wartezustand blinkt er
            if x >= bx and x < bx + BS and y >= by and y < by + BS and
               not (game = G_WAIT and hb = '1') then
                rr := x"FF"; gg := x"E0"; bb := x"00";
            end if;

            -- Text: Hintergrund abdunkeln, Schrift weiss
            if txt_box = '1' or cr_box = '1' then
                rr := '0' & rr(7 downto 1); gg := '0' & gg(7 downto 1); bb := '0' & bb(7 downto 1);
            end if;
            if txt_pix = '1' or cr_pix = '1' then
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
