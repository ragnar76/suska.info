------------------------------------------------------------------------
-- Serieller Dividierer ohne Vorzeichen: q = num / den, ein Bit pro Takt.
-- start fuer einen Takt; busy bleibt 1, bis q nach W Takten gueltig ist.
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SERIAL_DIV is
    generic(W : integer := 18); -- Breite von Zaehler und Quotient
    port(
        clk   : in  std_logic;
        start : in  std_logic;
        num   : in  natural range 0 to 2**W - 1;
        den   : in  natural range 1 to 1023;
        busy  : out std_logic;
        q     : out natural range 0 to 2**W - 1
    );
end entity SERIAL_DIV;

architecture rtl of SERIAL_DIV is
    signal n    : unsigned(W - 1 downto 0) := (others => '0');
    signal d    : unsigned(10 downto 0) := (others => '0');
    signal r    : unsigned(10 downto 0) := (others => '0');
    signal cnt  : integer range 0 to W := 0;
begin
    process(clk)
        variable rr : unsigned(11 downto 0);
    begin
        if rising_edge(clk) then
            if start = '1' then
                n <= to_unsigned(num, W); d <= to_unsigned(den, 11); r <= (others => '0'); cnt <= W;
            elsif cnt /= 0 then
                rr := r & n(W - 1);
                if rr >= ('0' & d) then
                    r <= resize(rr - ('0' & d), 11);
                    n <= n(W - 2 downto 0) & '1';
                else
                    r <= rr(10 downto 0);
                    n <= n(W - 2 downto 0) & '0';
                end if;
                cnt <= cnt - 1;
            end if;
        end if;
    end process;
    busy <= '1' when cnt /= 0 or start = '1' else '0';
    q    <= to_integer(n);
end architecture rtl;
