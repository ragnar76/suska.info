-- Nur fuer die Simulation (GHDL): ersetzt die altpll-Instanz.
library ieee;
use ieee.std_logic_1164.all;

entity PLL_25M is
    port(
        areset : in  std_logic;
        inclk0 : in  std_logic;
        c0     : out std_logic;
        locked : out std_logic
    );
end entity PLL_25M;

architecture sim of PLL_25M is
    constant T_HALF : time := 19864 ps; -- 25,171 MHz
    signal clk : std_logic := '0';
begin
    clk    <= not clk after T_HALF;
    c0     <= clk;
    locked <= '0', '1' after 2 us;
end architecture sim;
