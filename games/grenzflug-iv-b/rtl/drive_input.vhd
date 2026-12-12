------------------------------------------------------------------------
-- Joystick- und Driving-Controller-Eingabe fuer eigene Suska-IV-B-Cores
--
-- Eingang sind die beiden Joystick-Bytes aus IKBD (Bit 0 hoch, 1 runter,
-- 2 links, 3 rechts, 7 Feuer).
--
-- Driving Controller (Atari CX20): liefert auf hoch/runter einen
-- 2-Bit-Gray-Code. Er wird je Port automatisch erkannt, sobald beide Bits
-- gleichzeitig gesetzt sind (das kann ein Joystick nicht). Ab dann zaehlen
-- an diesem Port hoch/runter nicht mehr als Joystick, sondern als Drehung.
-- rst setzt die Erkennung zurueck.
--
-- Gray-Folge 00 -> 01 -> 11 -> 10 -> 00 zaehlt +1 (in Pong: Schlaeger
-- nach unten), die Gegenrichtung -1. Ein Sprung um zwei Stellungen
-- (verpasster Zwischenschritt) wird verworfen.
--
-- Ausgaenge:
--   up, down, left, right, fire : Joystick, beide Ports ODER-verknuepft
--   delta : Drehschritte im letzten Bild, gueltig ab dem Takt nach
--           frame_tick bis zum naechsten frame_tick
--   det   : Driving Controller an Port 0 / 1 erkannt
------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

entity DRIVE_INPUT is
    port(
        clk        : in  std_logic;
        rst        : in  std_logic;
        frame_tick : in  std_logic;
        joy0       : in  std_logic_vector(7 downto 0);
        joy1       : in  std_logic_vector(7 downto 0);

        up, down, left, right, fire : out std_logic;
        delta      : out integer range -32 to 32;
        det        : out std_logic_vector(0 to 1)
    );
end entity DRIVE_INPUT;

architecture rtl of DRIVE_INPUT is
    type gray_t is array (0 to 1) of std_logic_vector(1 downto 0);
    signal gray_old : gray_t := (others => "00");
    signal det_i    : std_logic_vector(0 to 1) := "00";
    signal acc      : integer range -32 to 32 := 0;
    signal delta_i  : integer range -32 to 32 := 0;

    function pos(g : std_logic_vector(1 downto 0)) return integer is
    begin
        case g is
            when "00"   => return 0;
            when "01"   => return 1;
            when "11"   => return 2;
            when others => return 3;
        end case;
    end function;
begin

    P_GRAY: process(clk)
        variable a     : integer range -32 to 32;
        variable g_new : std_logic_vector(1 downto 0);
        variable step  : integer range 0 to 3;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                gray_old <= (others => "00"); det_i <= "00"; acc <= 0; delta_i <= 0;
            else
                a := acc;
                for i in 0 to 1 loop
                    if i = 0 then g_new := joy0(1 downto 0); else g_new := joy1(1 downto 0); end if;
                    if g_new /= gray_old(i) then
                        if g_new = "11" then det_i(i) <= '1'; end if;
                        if det_i(i) = '1' or g_new = "11" then
                            step := (pos(g_new) - pos(gray_old(i))) mod 4;
                            if step = 1 and a < 32 then a := a + 1;
                            elsif step = 3 and a > -32 then a := a - 1;
                            end if;
                        end if;
                        gray_old(i) <= g_new;
                    end if;
                end loop;
                if frame_tick = '1' then
                    delta_i <= a;
                    acc <= 0;
                else
                    acc <= a;
                end if;
            end if;
        end if;
    end process P_GRAY;

    up    <= (joy0(0) and not det_i(0)) or (joy1(0) and not det_i(1));
    down  <= (joy0(1) and not det_i(0)) or (joy1(1) and not det_i(1));
    left  <= joy0(2) or joy1(2);
    right <= joy0(3) or joy1(3);
    fire  <= joy0(7) or joy1(7);
    delta <= delta_i;
    det   <= det_i;

end architecture rtl;
