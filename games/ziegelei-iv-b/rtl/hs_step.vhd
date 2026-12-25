------------------------------------------------------------------------
-- Buchstabenwahl fuer die Bestenliste (HISCORE): macht aus Tasten,
-- Joystick, Driving Controller und Maus einmal pro Bild (tick) einen
-- Schritt von -3 bis 3. Gehaltene Richtungen wiederholen sich, 24
-- Mausschritte sind ein Buchstabe. step gilt vom Takt nach tick an bis
-- zum naechsten tick.
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity HS_STEP is
    port(
        clk      : in  std_logic;
        rst      : in  std_logic;
        tick     : in  std_logic;
        left     : in  std_logic;
        right    : in  std_logic;
        delta    : in  integer range -32 to 32;  -- DRIVE_INPUT
        m_strobe : in  std_logic := '0';
        m_dx     : in  integer range -128 to 127 := 0;
        step     : out integer range -3 to 3
    );
end entity;

architecture rtl of HS_STEP is
    signal acc    : integer range -255 to 255 := 0;
    signal held_l, held_r : std_logic := '0';
    signal rep    : integer range 0 to 15 := 0;
begin
    process(clk)
        variable a, s : integer range -512 to 511;
    begin
        if rising_edge(clk) then
            a := acc;
            if tick = '1' then
                s := -delta;
                if a >= 24 then s := s + 1; a := a - 24;
                elsif a <= -24 then s := s - 1; a := a + 24; end if;
                held_l <= left; held_r <= right;
                if left /= right then
                    if (left = '1' and held_l = '0') or (right = '1' and held_r = '0') then
                        rep <= 12;
                        if left = '1' then s := s - 1; else s := s + 1; end if;
                    elsif rep = 0 then
                        rep <= 5;
                        if left = '1' then s := s - 1; else s := s + 1; end if;
                    else rep <= rep - 1; end if;
                end if;
                if s > 3 then s := 3; elsif s < -3 then s := -3; end if;
                step <= s;
            end if;
            if m_strobe = '1' then
                a := a + m_dx;
                if a > 200 then a := 200; elsif a < -200 then a := -200; end if;
            end if;
            acc <= a;
            if rst = '1' then acc <= 0; held_l <= '0'; held_r <= '0'; rep <= 0; step <= 0; end if;
        end if;
    end process;
end architecture;
