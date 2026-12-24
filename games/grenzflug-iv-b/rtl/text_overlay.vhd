------------------------------------------------------------------------
-- Textzeilen fuer die Suska-Spiele: eine grosse Zeile (Pixel 4x4) und
-- eine kleine (Pixel 2x2), jeweils waagerecht zentriert. Schrift 5x7 in
-- einem 8 Pixel breiten Raster (Grossbuchstaben A-Z, Leerzeichen und die
-- Zeichen der Copyright-Zeile).
--
-- Solange msg_big einen Spielnamen zeigt (Titelseite), steht darunter
-- zusaetzlich dauerhaft die kleine Zeile "(c) by suska.info".
--
-- Laeuft in drei Registerstufen und rechnet dafuer drei Pixel voraus:
-- pix und box gelten fuer den Pixel, auf dem hcnt/vcnt im selben Takt
-- stehen. Sie lassen sich also wie jede andere Bedingung aus hcnt und
-- vcnt im Bildaufbau verwenden.
--
-- Meldungen (msg_big / msg_small):
--   0 keine, 1 GAME OVER, 2 PRESS BUTTON TO PLAY, 3 YOU WIN, 4 YOU LOSE,
--   5 PONG, 6 ZIEGELEI, 7 HIMMELSWACHT, 8 GRENZFLUG, 9 LINDWURM,
--   10 WAVE CLEARED, 11 GET READY, 12 SPINNENNETZ,
--   13 (c) by suska.info, 14-15 frei (leer)
-- box ist '1' im Rechteck um eine sichtbare Zeile (4 Pixel Rand), damit
-- das Spiel den Hintergrund dort abdunkeln kann.
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity TEXT_OVERLAY is
    generic(
        Y_BIG   : integer := 176;  -- Oberkante der grossen Zeile (28 hoch)
        Y_SMALL : integer := 288;  -- Oberkante der kleinen Zeile (14 hoch)
        Y_COPY  : integer := 368   -- Oberkante der Copyright-Zeile (14 hoch)
    );
    port(
        clk       : in  std_logic;
        hcnt      : in  integer range 0 to 799;
        vcnt      : in  integer range 0 to 524;
        msg_big   : in  integer range 0 to 15;
        msg_small : in  integer range 0 to 15;
        pix       : out std_logic;
        box       : out std_logic
    );
end entity;

architecture rtl of TEXT_OVERLAY is
    constant LAT  : integer := 3;
    constant MAXL : integer := 20;

    constant M_COPY : integer := 13;

    -- 0 Leerzeichen, 1..26 A..Z, ab 27 die Zeichen aus EXTRA
    constant EXTRA : string(1 to 14) := "().abcfiknosuy";
    subtype code_t is integer range 0 to 40;
    type msg_codes_t is array (0 to MAXL - 1) of code_t;
    type msg_tab_t is array (0 to 15) of msg_codes_t;
    type len_tab_t is array (0 to 15) of integer range 0 to MAXL;

    type str_tab_t is array (0 to 15) of string(1 to MAXL);
    constant TXT : str_tab_t := (
        "                    ",
        "GAME OVER           ",
        "PRESS BUTTON TO PLAY",
        "YOU WIN             ",
        "YOU LOSE            ",
        "PONG                ",
        "ZIEGELEI            ",
        "HIMMELSWACHT        ",
        "GRENZFLUG           ",
        "LINDWURM            ",
        "WAVE CLEARED        ",
        "GET READY           ",
        "SPINNENNETZ         ",
        "(c) by suska.info   ",
        "                    ",
        "                    ");
    constant LEN : len_tab_t := (0, 9, 20, 7, 8, 4, 8, 12, 9, 8, 12, 9, 11, 17, 0, 0);

    function mk_tab return msg_tab_t is
        variable t : msg_tab_t;
        variable c : character;
    begin
        for m in 0 to 15 loop
            for i in 0 to MAXL - 1 loop
                c := TXT(m)(i + 1);
                if c >= 'A' and c <= 'Z' then
                    t(m)(i) := character'pos(c) - character'pos('A') + 1;
                else
                    t(m)(i) := 0;
                    for k in EXTRA'range loop
                        if c = EXTRA(k) then t(m)(i) := 26 + k; end if;
                    end loop;
                end if;
            end loop;
        end loop;
        return t;
    end function;
    constant MSG : msg_tab_t := mk_tab;

    -- Titelseite: msg_big ist einer der Spielnamen
    function is_title(m : integer) return boolean is
    begin
        return (m >= 5 and m <= 9) or m = 12;
    end function;

    -- Schrift: 7 Zeilen zu je 5 Bit (Bit 4 = links)
    type glyph_t is array (0 to 6) of std_logic_vector(4 downto 0);
    type font_t is array (0 to 40) of glyph_t;
    constant FONT : font_t := (
        ("00000","00000","00000","00000","00000","00000","00000"), -- ' '
        ("01110","10001","10001","11111","10001","10001","10001"), -- A
        ("11110","10001","10001","11110","10001","10001","11110"), -- B
        ("01110","10001","10000","10000","10000","10001","01110"), -- C
        ("11110","10001","10001","10001","10001","10001","11110"), -- D
        ("11111","10000","10000","11110","10000","10000","11111"), -- E
        ("11111","10000","10000","11110","10000","10000","10000"), -- F
        ("01110","10001","10000","10111","10001","10001","01111"), -- G
        ("10001","10001","10001","11111","10001","10001","10001"), -- H
        ("01110","00100","00100","00100","00100","00100","01110"), -- I
        ("00111","00010","00010","00010","00010","10010","01100"), -- J
        ("10001","10010","10100","11000","10100","10010","10001"), -- K
        ("10000","10000","10000","10000","10000","10000","11111"), -- L
        ("10001","11011","10101","10101","10001","10001","10001"), -- M
        ("10001","10001","11001","10101","10011","10001","10001"), -- N
        ("01110","10001","10001","10001","10001","10001","01110"), -- O
        ("11110","10001","10001","11110","10000","10000","10000"), -- P
        ("01110","10001","10001","10001","10101","10010","01101"), -- Q
        ("11110","10001","10001","11110","10100","10010","10001"), -- R
        ("01111","10000","10000","01110","00001","00001","11110"), -- S
        ("11111","00100","00100","00100","00100","00100","00100"), -- T
        ("10001","10001","10001","10001","10001","10001","01110"), -- U
        ("10001","10001","10001","10001","10001","01010","00100"), -- V
        ("10001","10001","10001","10101","10101","10101","01010"), -- W
        ("10001","10001","01010","00100","01010","10001","10001"), -- X
        ("10001","10001","01010","00100","00100","00100","00100"), -- Y
        ("11111","00001","00010","00100","01000","10000","11111"), -- Z
        ("00010","00100","01000","01000","01000","00100","00010"), -- (
        ("01000","00100","00010","00010","00010","00100","01000"), -- )
        ("00000","00000","00000","00000","00000","01100","01100"), -- .
        ("00000","00000","01110","00001","01111","10001","01111"), -- a
        ("10000","10000","10110","11001","10001","10001","11110"), -- b
        ("00000","00000","01110","10000","10000","10001","01110"), -- c
        ("00110","01001","01000","11100","01000","01000","01000"), -- f
        ("00100","00000","01100","00100","00100","00100","01110"), -- i
        ("10000","10000","10010","10100","11000","10100","10010"), -- k
        ("00000","00000","10110","11001","10001","10001","10001"), -- n
        ("00000","00000","01110","10001","10001","10001","01110"), -- o
        ("00000","00000","01110","10000","01110","00001","11110"), -- s
        ("00000","00000","10001","10001","10001","10011","01101"), -- u
        ("00000","00000","10001","10001","01111","00001","01110")  -- y
    );

    -- Stufe 1
    signal s1_act, s1_box : std_logic := '0';
    signal s1_msg  : integer range 0 to 15 := 0;
    signal s1_ci   : integer range 0 to MAXL - 1 := 0;
    signal s1_fx   : integer range 0 to 7 := 0;
    signal s1_fy   : integer range 0 to 6 := 0;
    -- Stufe 2
    signal s2_act, s2_box : std_logic := '0';
    signal s2_code : code_t := 0;
    signal s2_fx   : integer range 0 to 7 := 0;
    signal s2_fy   : integer range 0 to 6 := 0;
begin
    process(clk)
        variable x, y, rel, ry, w, x0 : integer;
        variable ru : unsigned(10 downto 0);
        variable g  : std_logic_vector(4 downto 0);
    begin
        if rising_edge(clk) then
            -- Stufe 1: welche Zeile, welches Zeichen, welcher Pixel darin
            x := hcnt + LAT;
            y := vcnt;
            s1_act <= '0'; s1_box <= '0';
            s1_msg <= 0; s1_ci <= 0; s1_fx <= 0; s1_fy <= 0;
            if msg_big /= 0 and y >= Y_BIG - 4 and y < Y_BIG + 32 then
                w := LEN(msg_big) * 32;
                x0 := 320 - w / 2;
                rel := x - x0;
                if rel >= -4 and rel < w + 4 then s1_box <= '1'; end if;
                ry := y - Y_BIG;
                if rel >= 0 and rel < w and ry >= 0 and ry < 28 then
                    ru := to_unsigned(rel, 11);
                    s1_act <= '1'; s1_msg <= msg_big;
                    s1_ci <= to_integer(ru(9 downto 5));
                    s1_fx <= to_integer(ru(4 downto 2));
                    s1_fy <= ry / 4;
                end if;
            elsif msg_small /= 0 and y >= Y_SMALL - 4 and y < Y_SMALL + 18 then
                w := LEN(msg_small) * 16;
                x0 := 320 - w / 2;
                rel := x - x0;
                if rel >= -4 and rel < w + 4 then s1_box <= '1'; end if;
                ry := y - Y_SMALL;
                if rel >= 0 and rel < w and ry >= 0 and ry < 14 then
                    ru := to_unsigned(rel, 11);
                    s1_act <= '1'; s1_msg <= msg_small;
                    s1_ci <= to_integer(ru(8 downto 4));
                    s1_fx <= to_integer(ru(3 downto 1));
                    s1_fy <= ry / 2;
                end if;
            elsif is_title(msg_big) and y >= Y_COPY - 4 and y < Y_COPY + 18 then
                w := LEN(M_COPY) * 16;
                x0 := 320 - w / 2;
                rel := x - x0;
                if rel >= -4 and rel < w + 4 then s1_box <= '1'; end if;
                ry := y - Y_COPY;
                if rel >= 0 and rel < w and ry >= 0 and ry < 14 then
                    ru := to_unsigned(rel, 11);
                    s1_act <= '1'; s1_msg <= M_COPY;
                    s1_ci <= to_integer(ru(8 downto 4));
                    s1_fx <= to_integer(ru(3 downto 1));
                    s1_fy <= ry / 2;
                end if;
            end if;

            -- Stufe 2: Zeichencode
            s2_act <= s1_act; s2_box <= s1_box;
            s2_code <= MSG(s1_msg)(s1_ci);
            s2_fx <= s1_fx; s2_fy <= s1_fy;

            -- Stufe 3: Schriftpixel
            g := FONT(s2_code)(s2_fy);
            pix <= '0';
            if s2_act = '1' and s2_fx < 5 and g(4 - s2_fx) = '1' then pix <= '1'; end if;
            box <= s2_box;
        end if;
    end process;
end architecture;
