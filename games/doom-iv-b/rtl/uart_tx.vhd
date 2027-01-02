-- Serieller Sender, 8N1, mit Warteschlange fuer 63 Zeichen. Ist sie voll, geht das Zeichen verloren.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity UART_TX is
    generic(DIV : integer := 2240);                         -- Takte je Bit
    port(
        clk, rst, we : in std_logic;
        data  : in  std_logic_vector(7 downto 0);
        empty : out std_logic;
        txd   : out std_logic := '1'
    );
end entity;

architecture rtl of UART_TX is
    type fifo_t is array (0 to 63) of std_logic_vector(7 downto 0);
    signal fifo   : fifo_t := (others => (others => '0'));
    signal fw, fr : unsigned(5 downto 0) := (others => '0');
    signal sh     : std_logic_vector(8 downto 0) := (others => '1');
    signal n      : integer range 0 to 10 := 0;
    signal c      : integer range 0 to DIV - 1 := 0;
begin
    empty <= '1' when fw = fr and n = 0 else '0';
    process(clk) begin
        if rising_edge(clk) then
            if we = '1' and fw + 1 /= fr then fifo(to_integer(fw)) <= data; fw <= fw + 1; end if;
            if n = 0 then
                txd <= '1'; c <= DIV - 1;
                if fw /= fr then sh <= '1' & fifo(to_integer(fr)); fr <= fr + 1; n <= 10; txd <= '0'; end if;
            elsif c /= 0 then c <= c - 1;
            else
                c <= DIV - 1; n <= n - 1;
                txd <= sh(0); sh <= '1' & sh(8 downto 1);
            end if;
            if rst = '1' then fw <= (others => '0'); fr <= (others => '0'); n <= 0; txd <= '1'; end if;
        end if;
    end process;
end architecture;
