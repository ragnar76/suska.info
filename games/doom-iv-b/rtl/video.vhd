------------------------------------------------------------------------
-- Bildausgabe 640 x 480 bei 60 Hz mit zwei Betriebsarten:
--   gfx = '0': Text 40 x 30 (Daten = Farbe(7..6) & Zeichen - 32 (5..0),
--              Farben 0 weiss, 1 grau, 2 gruen, 3 rot)
--   gfx = '1': 320 x 200 mit 256 Farben, verdoppelt auf 640 x 400, oben und
--              unten 40 Zeilen Rand. Zwei Bildseiten zu je 64 KB, vier
--              Pixel je Wort, das linke in Bit 7..0. Palette 256 x RGB888.
-- gfx und page werden zu Beginn der Austastluecke uebernommen, page_act
-- zeigt die gerade sichtbare Seite.
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.font_pkg.all;

entity VIDEO is
    generic(HDMI_FORMAT : boolean := true);
    port(
        clk      : in  std_logic;
        t_we, p_we, f_we : in std_logic;                    -- Text, Palette, Bildspeicher
        waddr    : in  std_logic_vector(14 downto 0);
        wdata    : in  std_logic_vector(31 downto 0);
        faddr    : in  std_logic_vector(14 downto 0);
        fdata    : in  std_logic_vector(31 downto 0);
        gfx, page : in std_logic;
        page_act : out std_logic;                           -- im Pixeltakt
        pclk, rst : in std_logic;
        V_R, V_G, V_B : out std_logic_vector(9 downto 0);
        V_HSYNC, V_VSYNC : out std_logic
    );
end entity;

architecture rtl of VIDEO is
    type tram_t is array (0 to 2047) of std_logic_vector(7 downto 0);
    type fram_t is array (0 to 32767) of std_logic_vector(31 downto 0);
    type pram_t is array (0 to 255) of std_logic_vector(23 downto 0);
    signal tram : tram_t := (others => (others => '0'));
    signal fram : fram_t;
    signal pram : pram_t;
    signal h : integer range 0 to 799 := 0;
    signal v : integer range 0 to 524 := 0;
    signal q : std_logic_vector(7 downto 0) := (others => '0');
    signal fq : std_logic_vector(31 downto 0) := (others => '0');
    signal pq : std_logic_vector(23 downto 0) := (others => '0');
    signal x1, y1 : integer range 0 to 15 := 0;
    signal b1 : std_logic_vector(1 downto 0) := "00";
    signal de, hs, vs, ga : std_logic_vector(0 to 1) := (others => '0');
    signal col : std_logic_vector(1 downto 0) := "00";
    signal pix : std_logic := '0';
    signal gs, ps : std_logic_vector(1 downto 0) := "00";
    signal g_act, p_act : std_logic := '0';
    signal ta : unsigned(10 downto 0);
    signal fa : unsigned(13 downto 0);
    signal pa : std_logic_vector(7 downto 0);
begin
    process(clk) begin
        if rising_edge(clk) then
            if t_we = '1' then tram(to_integer(unsigned(waddr(10 downto 0)))) <= wdata(7 downto 0); end if;
        end if;
    end process;
    process(clk) begin
        if rising_edge(clk) then
            if f_we = '1' then fram(to_integer(unsigned(faddr))) <= fdata; end if;
        end if;
    end process;
    process(clk) begin
        if rising_edge(clk) then
            if p_we = '1' then pram(to_integer(unsigned(waddr(7 downto 0)))) <= wdata(23 downto 0); end if;
        end if;
    end process;

    process(all)
        variable hu, vu, vg : unsigned(9 downto 0);
    begin
        hu := to_unsigned(h, 10); vu := to_unsigned(v, 10); vg := vu - 40;
        ta <= resize(vu(8 downto 4) * to_unsigned(40, 6), 11) + hu(9 downto 4);
        fa <= resize(vg(8 downto 1) * to_unsigned(80, 7), 14) + hu(9 downto 3);
        case b1 is
            when "00" => pa <= fq(7 downto 0);
            when "01" => pa <= fq(15 downto 8);
            when "10" => pa <= fq(23 downto 16);
            when others => pa <= fq(31 downto 24);
        end case;
    end process;
    process(pclk) begin
        if rising_edge(pclk) then q <= tram(to_integer(ta)); end if;
    end process;
    process(pclk) begin
        if rising_edge(pclk) then fq <= fram(to_integer(p_act & fa)); end if;
    end process;
    process(pclk) begin
        if rising_edge(pclk) then pq <= pram(to_integer(unsigned(pa))); end if;
    end process;
    page_act <= p_act;

    process(pclk)
        variable hu, vu : unsigned(9 downto 0);
        variable c : std_logic_vector(23 downto 0);
        variable g : row5_t;
    begin
        if rising_edge(pclk) then
            gs <= gs(0) & gfx; ps <= ps(0) & page;
            if h = 799 then
                h <= 0;
                if v = 524 then v <= 0; else v <= v + 1; end if;
                if v = 479 then g_act <= gs(1); p_act <= ps(1); end if;
            else h <= h + 1; end if;

            -- Stufe 1: Speicher lesen
            hu := to_unsigned(h, 10); vu := to_unsigned(v, 10);
            x1 <= to_integer(hu(3 downto 0)); y1 <= to_integer(vu(3 downto 0)); b1 <= std_logic_vector(hu(2 downto 1));
            de(0) <= '0'; if h < 640 and v < 480 then de(0) <= '1'; end if;
            ga(0) <= '0'; if v >= 40 and v < 440 then ga(0) <= '1'; end if;
            hs(0) <= '1'; if h >= 656 and h < 752 then hs(0) <= '0'; end if;
            vs(0) <= '1'; if v >= 490 and v < 492 then vs(0) <= '0'; end if;
            -- Stufe 2: Schrift (10 x 14 Pixel) und Palette
            pix <= '0'; col <= q(7 downto 6);
            if x1 >= 3 and x1 < 13 and y1 < 14 then
                g := FONT(to_integer(unsigned(q(5 downto 0))))(y1 / 2);
                pix <= g(4 - (x1 - 3) / 2);
            end if;
            de(1) <= de(0); hs(1) <= hs(0); vs(1) <= vs(0); ga(1) <= ga(0);
            -- Stufe 3: Farbe und Ausgang
            case col is
                when "00" => c := x"FFFFFF";
                when "01" => c := x"90A0B8";
                when "10" => c := x"50E860";
                when others => c := x"FF5048";
            end case;
            if pix = '0' then c := x"081020"; end if;
            if g_act = '1' then c := pq; if ga(1) = '0' then c := x"000000"; end if; end if;
            if de(1) = '0' then c := x"000000"; end if;
            if HDMI_FORMAT then
                V_R <= "00" & c(23 downto 16); V_G <= "00" & c(15 downto 8); V_B <= de(1) & '0' & c(7 downto 0);
            else
                V_R <= c(23 downto 16) & "00"; V_G <= c(15 downto 8) & "00"; V_B <= c(7 downto 0) & "00";
            end if;
            V_HSYNC <= hs(1); V_VSYNC <= vs(1);
            if rst = '1' then h <= 0; v <= 0; g_act <= '0'; p_act <= '0'; end if;
        end if;
    end process;
end architecture;
