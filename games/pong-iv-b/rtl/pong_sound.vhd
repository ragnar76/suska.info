------------------------------------------------------------------------
-- Toene fuer Pong ueber den Audio-DAC der Suska-IV-B (AD5302)
--
-- Protokoll wie im Suska-Core (WF_AUDIO_DAC, Configware 2K25A,
-- AUDIO_DAC/wf_audio_dac.vhd), hier neu geschrieben:
--   16-Bit-Wort, MSB zuerst, SYNCn low waehrend der Uebertragung,
--   der DAC uebernimmt jedes Bit mit der fallenden SCLK-Flanke.
--   Bit 15    : Kanal, '0' = A (links), '1' = B (rechts)
--   Bit 14    : Referenz-Puffer, '0' = ungepuffert
--   Bit 13..12: Power-Down, "00" = normaler Betrieb
--   Bit 11..4 : Datenwert, vorzeichenlos, 0x80 = Mitte (Stille)
--   Bit 3..0  : ohne Bedeutung
--   Nach beiden Kanaelen kurzer LDACn-Puls: beide Ausgaenge gleichzeitig.
--
-- SCLK = clk/16 (ca. 1,6 MHz), eine Abtastung alle 1024 Takte (ca. 24,6 kHz).
--
-- Toene (Rechteck), je ein Takt-Puls startet:
--   paddle : 480 Hz, 5 Bilder     (Schlaeger)
--   wall   : 240 Hz, 5 Bilder     (Bande)
--   score  : 160 Hz, 20 Bilder    (Punkt)
------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity PONG_SOUND is
    generic(
        CLK_HZ  : integer := 25171000;
        VOLUME  : integer range 0 to 127 := 48 -- Ausschlag um die Mitte
    );
    port(
        clk        : in  std_logic;
        rst        : in  std_logic;
        enable     : in  std_logic; -- '0' = stumm
        frame_tick : in  std_logic;
        snd_paddle : in  std_logic;
        snd_wall   : in  std_logic;
        snd_score  : in  std_logic;
        snd_win    : in  std_logic; -- Siegesmelodie
        snd_code   : in  std_logic; -- zwei Toene, Code angenommen

        DAC_SCLK   : out std_logic;
        DAC_SDATA  : out std_logic;
        DAC_SYNCn  : out std_logic;
        DAC_LDACn  : out std_logic
    );
end entity PONG_SOUND;

architecture rtl of PONG_SOUND is
    constant HP_PADDLE : integer := CLK_HZ / (2 * 480);
    constant HP_WALL   : integer := CLK_HZ / (2 * 240);
    constant HP_SCORE  : integer := CLK_HZ / (2 * 160);

    -- Tonfolgen: 1..8 Siegesmelodie, 9..10 Code angenommen; eine Folge
    -- endet, wo STAY '0' ist
    type int_t is array (1 to 10) of integer;
    constant FREQ : int_t := (523, 659, 587, 784, 698, 880, 784, 1047, 880, 1320);
    constant DURS : int_t := (9,   9,   5,   14,  9,   9,   5,   31,   6,   14);
    constant STAY : std_logic_vector(1 to 10) := "1111111010";
    function hp_table return int_t is
        variable t : int_t;
    begin
        for i in t'range loop t(i) := CLK_HZ / (2 * FREQ(i)); end loop;
        return t;
    end function;
    constant HP : int_t := hp_table;
    signal seq       : integer range 0 to 10 := 0; -- laufender Ton der Folge, 0 = keine

    -- Tongenerator
    signal half_per  : integer range 0 to HP_SCORE := HP_PADDLE;
    signal tone_cnt  : integer range 0 to HP_SCORE := 0;
    signal sq        : std_logic := '0';
    signal dur       : integer range 0 to 31 := 0;
    signal sample    : unsigned(7 downto 0) := x"80";

    -- DAC-Schnittstelle
    type dac_state_t is (D_WAIT, D_BIT_HI, D_BIT_LO, D_GAP, D_LDAC);
    signal dstate    : dac_state_t := D_WAIT;
    signal div       : integer range 0 to 1023 := 0; -- Abtastperiode
    signal ph        : integer range 0 to 15 := 0;   -- Taktphase innerhalb eines Bits / einer Pause
    signal bitn      : integer range 0 to 15 := 15;
    signal chan      : std_logic := '0';
    signal word      : std_logic_vector(15 downto 0) := (others => '0');
    signal sclk_i, sdata_i, sync_i, ldac_i : std_logic := '1';
begin

    ------------------------------------------------------------------
    -- Tongenerator
    ------------------------------------------------------------------
    P_TONE: process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                dur <= 0; sq <= '0'; tone_cnt <= 0; seq <= 0;
            else
                -- neues Ereignis; Punkt hat Vorrang
                if snd_win = '1' then
                    half_per <= HP(1); dur <= DURS(1); tone_cnt <= 0; seq <= 1;
                elsif snd_code = '1' then
                    half_per <= HP(9); dur <= DURS(9); tone_cnt <= 0; seq <= 9;
                elsif snd_score = '1' then
                    half_per <= HP_SCORE; dur <= 20; tone_cnt <= 0; seq <= 0;
                elsif snd_paddle = '1' then
                    half_per <= HP_PADDLE; dur <= 5; tone_cnt <= 0; seq <= 0;
                elsif snd_wall = '1' then
                    half_per <= HP_WALL; dur <= 5; tone_cnt <= 0; seq <= 0;
                else
                    if frame_tick = '1' and dur /= 0 then
                        dur <= dur - 1;
                        if dur = 1 and seq /= 0 then
                            if STAY(seq) = '1' then
                                half_per <= HP(seq + 1); dur <= DURS(seq + 1); seq <= seq + 1;
                            else
                                seq <= 0;
                            end if;
                        end if;
                    end if;
                    if tone_cnt >= half_per - 1 then
                        tone_cnt <= 0;
                        sq <= not sq;
                    else
                        tone_cnt <= tone_cnt + 1;
                    end if;
                end if;

                if dur = 0 or enable = '0' then
                    sample <= x"80";
                elsif sq = '1' then
                    sample <= to_unsigned(128 + VOLUME, 8);
                else
                    sample <= to_unsigned(128 - VOLUME, 8);
                end if;
            end if;
        end if;
    end process P_TONE;

    ------------------------------------------------------------------
    -- AD5302: alle 1024 Takte Kanal A, dann Kanal B, dann LDACn
    ------------------------------------------------------------------
    P_DAC: process(clk)
    begin
        if rising_edge(clk) then
            if div = 1023 then div <= 0; else div <= div + 1; end if;

            if rst = '1' then
                dstate <= D_WAIT;
                sclk_i <= '0'; sdata_i <= '0'; sync_i <= '1'; ldac_i <= '1';
                chan <= '0';
            else
                case dstate is
                    when D_WAIT =>
                        sclk_i <= '0'; sync_i <= '1'; ldac_i <= '1';
                        if div = 0 then
                            chan   <= '0';
                            word   <= '0' & "000" & std_logic_vector(sample) & "0000";
                            sync_i <= '0';
                            bitn   <= 15;
                            ph     <= 0;
                            dstate <= D_BIT_HI;
                        end if;

                    when D_BIT_HI =>
                        -- Daten anlegen, SCLK hoch
                        sdata_i <= word(bitn);
                        sclk_i  <= '1';
                        if ph = 7 then ph <= 0; dstate <= D_BIT_LO; else ph <= ph + 1; end if;

                    when D_BIT_LO =>
                        -- fallende Flanke: DAC uebernimmt das Bit
                        sclk_i <= '0';
                        if ph = 7 then
                            ph <= 0;
                            if bitn = 0 then
                                sync_i <= '1';
                                dstate <= D_GAP;
                            else
                                bitn   <= bitn - 1;
                                dstate <= D_BIT_HI;
                            end if;
                        else
                            ph <= ph + 1;
                        end if;

                    when D_GAP =>
                        -- kurze Pause mit SYNCn high, dann Kanal B oder LDACn
                        if ph = 15 then
                            ph <= 0;
                            if chan = '0' then
                                chan   <= '1';
                                word   <= '1' & "000" & std_logic_vector(sample) & "0000";
                                sync_i <= '0';
                                bitn   <= 15;
                                dstate <= D_BIT_HI;
                            else
                                ldac_i <= '0';
                                dstate <= D_LDAC;
                            end if;
                        else
                            ph <= ph + 1;
                        end if;

                    when D_LDAC =>
                        if ph = 15 then
                            ph <= 0;
                            ldac_i <= '1';
                            dstate <= D_WAIT;
                        else
                            ph <= ph + 1;
                        end if;
                end case;
            end if;
        end if;
    end process P_DAC;

    DAC_SCLK  <= sclk_i;
    DAC_SDATA <= sdata_i;
    DAC_SYNCn <= sync_i;
    DAC_LDACn <= ldac_i;

end architecture rtl;
