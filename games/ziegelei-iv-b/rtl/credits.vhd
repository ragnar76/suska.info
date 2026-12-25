------------------------------------------------------------------------
-- Danksagung: ein Feld mit sieben Textzeilen, Lage und Zeitverhalten wie
-- die Bestenliste (HISCORE). pix, hl und box gelten fuer hcnt/vcnt im
-- selben Takt.
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.font_pkg.all;

entity CREDITS is
    port(
        clk  : in  std_logic;
        hcnt : in  integer range 0 to 799;
        vcnt : in  integer range 0 to 524;
        show : in  std_logic;
        pix  : out std_logic;
        hl   : out std_logic;
        box  : out std_logic
    );
end entity;

architecture rtl of CREDITS is
    type lines_t is array (0 to 6) of string(1 to 20);
    constant TXT : lines_t := (
        "     THANKS TO      ",
        "                    ",
        "  WOLFGANG F#RSTER  ",
        "     UDO MATTHE     ",
        "                    ",
        "     SUSKA IV-B     ",
        " (C) BY SUSKA.INFO  ");
    type codes_t is array (0 to 6, 0 to 19) of fcode_t;
    function mk return codes_t is
        variable t : codes_t;
    begin
        for l in 0 to 6 loop
            for i in 0 to 19 loop t(l, i) := fcode(TXT(l)(i + 1)); end loop;
        end loop;
        return t;
    end function;
    constant CODES : codes_t := mk;
    constant X0 : integer := 160;
    constant Y0 : integer := 128;   -- Zeilenabstand 32
    signal s1_act, s1_box, s2_act, s2_box, s1_hl, s2_hl : std_logic := '0';
    signal s1_fx, s1_fy, s2_fx, s2_fy : integer range 0 to 7 := 0;
    signal s1_l  : integer range 0 to 6 := 0;
    signal s1_c  : integer range 0 to 19 := 0;
    signal s2_code : fcode_t := 0;
begin
    process(clk)
        variable x, y, rx, ry : integer range -1024 to 1023;
        variable ux, uy : unsigned(8 downto 0);
    begin
        if rising_edge(clk) then
            x := hcnt + 3; y := vcnt; rx := x - X0; ry := y - Y0;
            s1_act <= '0'; s1_box <= '0'; s1_hl <= '0'; s1_l <= 0; s1_c <= 0; s1_fx <= 0; s1_fy <= 0;
            if show = '1' and x >= 152 and x < 488 and y >= 116 and y < 354 then s1_box <= '1'; end if;
            if show = '1' and rx >= 0 and rx < 320 and ry >= 0 and ry < 224 then
                ux := to_unsigned(rx, 9); uy := to_unsigned(ry, 9);
                s1_c <= to_integer(ux(8 downto 4)); s1_fx <= to_integer(ux(3 downto 1));
                s1_l <= to_integer(uy(8 downto 5)); s1_fy <= to_integer(uy(3 downto 1));
                if uy(4) = '0' and uy(3 downto 1) /= 7 and ux(3 downto 1) < 5 then s1_act <= '1'; end if;
                if uy(8 downto 5) = 0 then s1_hl <= '1'; end if;
            end if;
            s2_act <= s1_act; s2_box <= s1_box; s2_hl <= s1_hl; s2_fx <= s1_fx; s2_fy <= s1_fy;
            s2_code <= CODES(s1_l, s1_c);
            pix <= '0';
            if s2_act = '1' then pix <= FONT(s2_code)(s2_fy)(4 - s2_fx); end if;
            hl <= s2_hl; box <= s2_box;
        end if;
    end process;
end architecture;
