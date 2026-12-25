------------------------------------------------------------------------
-- Tastenfolgen fuer Cheats, in allen Spielen gleich.
--
-- armed   : im Titelbild oder in der Vorfuehrung (en_code) wurden die acht
--           Richtungen des Codes eingegeben (Cursortasten oder Joystick).
--           Bleibt '1', bis eine falsche Richtung kommt, 5 s vergehen oder
--           en_code '0' wird. Feuer startet dann mit Cheat.
-- skip    : ein Takt, wenn im Spiel (en_skip) nacheinander die fuenf
--           Tasten der zweiten Folge gedrueckt wurden.
-- credits : Danksagung zeigen; Help oder H schaltet sie im Titelbild
--           (en_credits) um.
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity SECRETS is
    port(
        clk        : in  std_logic;
        rst        : in  std_logic;
        tick       : in  std_logic;
        keys       : in  std_logic_vector(0 to 127);
        up, down, left, right : in std_logic;   -- Joystick
        en_code    : in  std_logic;
        en_skip    : in  std_logic;
        en_credits : in  std_logic;
        armed      : out std_logic;
        skip       : out std_logic;
        credits    : out std_logic
    );
end entity;

architecture rtl of SECRETS is
    type dirs_t is array (0 to 7) of integer range 0 to 3;       -- 0 hoch, 1 runter, 2 links, 3 rechts
    constant CODE : dirs_t := (0, 0, 1, 1, 2, 3, 2, 3);
    type word_t is array (0 to 4) of integer range 0 to 127;     -- Scancodes
    constant SKIPW : word_t := (16#1E#, 16#13#, 16#32#, 16#17#, 16#31#);
    constant T_MAX : integer := 300;                             -- 5 s zwischen zwei Eingaben

    signal d, d_old : std_logic_vector(0 to 3) := (others => '0');
    signal w, w_old : std_logic_vector(0 to 4) := (others => '0');
    signal h, h_old : std_logic := '0';
    signal pos   : integer range 0 to 8 := 0;
    signal wpos  : integer range 0 to 4 := 0;
    signal t, wt : integer range 0 to T_MAX := 0;
    signal cr    : std_logic := '0';
begin
    armed   <= '1' when pos = 8 else '0';
    credits <= cr;

    process(clk)
    begin
        if rising_edge(clk) then
            skip <= '0';
            d(0) <= keys(16#48#) or up;   d(1) <= keys(16#50#) or down;
            d(2) <= keys(16#4B#) or left; d(3) <= keys(16#4D#) or right;
            for i in 0 to 4 loop w(i) <= keys(SKIPW(i)); end loop;
            h <= keys(16#62#) or keys(16#23#);
            d_old <= d; w_old <= w; h_old <= h;

            if tick = '1' then
                if t /= T_MAX then t <= t + 1; else pos <= 0; end if;
                if wt /= T_MAX then wt <= wt + 1; else wpos <= 0; end if;
            end if;

            for i in 0 to 3 loop
                if d(i) = '1' and d_old(i) = '0' then
                    t <= 0;
                    if pos < 8 and CODE(pos mod 8) = i then pos <= pos + 1;
                    elsif i = 0 then
                        if pos = 2 then pos <= 2; else pos <= 1; end if;
                    else pos <= 0; end if;
                end if;
            end loop;

            for i in 0 to 4 loop
                if w(i) = '1' and w_old(i) = '0' then
                    wt <= 0;
                    if i = wpos then
                        if i = 4 then wpos <= 0; skip <= '1'; else wpos <= wpos + 1; end if;
                    elsif i = 0 then wpos <= 1;
                    else wpos <= 0; end if;
                end if;
            end loop;

            if h = '1' and h_old = '0' then cr <= not cr; end if;

            if rst = '1' or en_code = '0' then pos <= 0; end if;
            if rst = '1' or en_skip = '0' then wpos <= 0; skip <= '0'; end if;
            if rst = '1' or en_credits = '0' then cr <= '0'; end if;
        end if;
    end process;
end architecture;
