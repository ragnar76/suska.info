------------------------------------------------------------------------
-- SPI-Schieber fuer die SD-Karte (Mode 0), 8 oder 32 Bit je Auftrag.
-- start8: sendet tx. start32: sendet 0xFF und liest vier Bytes, das erste
-- steht danach in rx(7..0). Halbe Taktperiode = half + 1 Takte.
-- MISO wird erst kurz vor der fallenden Flanke uebernommen, das laesst der
-- Karte fast eine ganze Periode Zeit. crc ist die CRC16 aller gelesenen
-- Bits seit crc_clr: nach einem Datenblock samt Pruefsumme ist sie 0.
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SPI_SD is
    port(
        clk, rst        : in  std_logic;
        start8, start32 : in  std_logic;
        tx              : in  std_logic_vector(7 downto 0);
        half            : in  std_logic_vector(7 downto 0);
        crc_clr         : in  std_logic;
        busy            : out std_logic;
        rx              : out std_logic_vector(31 downto 0);
        crc             : out std_logic_vector(15 downto 0);
        SD_CLK, SD_MOSI : out std_logic;
        SD_MISO         : in  std_logic
    );
end entity;

architecture rtl of SPI_SD is
    signal act, wide, ph, mi : std_logic := '0';
    signal n   : unsigned(4 downto 0) := (others => '0');
    signal dv  : unsigned(7 downto 0) := (others => '0');
    signal so  : std_logic_vector(7 downto 0) := x"FF";
    signal si  : std_logic_vector(31 downto 0) := (others => '1');
    signal c   : std_logic_vector(15 downto 0) := (others => '0');
begin
    busy <= act; SD_CLK <= ph; SD_MOSI <= so(7); crc <= c;
    process(clk)
        variable s : std_logic_vector(31 downto 0);
        variable f : std_logic;
    begin
        if rising_edge(clk) then
            mi <= SD_MISO;
            if act = '0' then
                ph <= '0'; dv <= (others => '0');
                if start8 = '1' then act <= '1'; wide <= '0'; n <= to_unsigned(7, 5); so <= tx;
                elsif start32 = '1' then act <= '1'; wide <= '1'; n <= to_unsigned(31, 5); so <= x"FF"; end if;
            elsif dv = unsigned(half) then
                dv <= (others => '0'); ph <= not ph;
                if ph = '1' then
                    s := si(30 downto 0) & mi; si <= s; so <= so(6 downto 0) & '1';
                    f := c(15) xor mi;
                    c <= c(14 downto 0) & '0';
                    if f = '1' then c <= (c(14 downto 0) & '0') xor x"1021"; end if;
                    n <= n - 1;
                    if n = 0 then
                        act <= '0'; so <= x"FF";
                        if wide = '1' then rx <= s(7 downto 0) & s(15 downto 8) & s(23 downto 16) & s(31 downto 24);
                        else rx <= x"000000" & s(7 downto 0); end if;
                    end if;
                end if;
            else dv <= dv + 1; end if;
            if crc_clr = '1' then c <= (others => '0'); end if;
            if rst = '1' then act <= '0'; ph <= '0'; so <= x"FF"; end if;
        end if;
    end process;
end architecture;
