------------------------------------------------------------------------
-- Zeichenwerk fuer den Doom-Core: zeichnet senkrechte (Waende, Figuren)
-- und waagerechte (Boden, Decke) Streifen selbststaendig in den
-- Bildspeicher, waehrend der Prozessor weiterrechnet.
--
-- Auftraege kommen als je vier Worte in eine Warteschlange (128 Auftraege):
--   0: 25..0 Textur (Byteadresse im SDRAM), 31..26 Farbtabelle
--   1: 15..0 Ziel (Bildpunkt 0..63999), 24..16 Anzahl - 1,
--      29..28 Art: 0 senkrecht, 1 waagerecht, 2 Textur-Cache leeren,
--      3 Bild fertig: auf die unsichtbare Seite kopieren und umschalten
--   2: Startwert, 3: Schrittweite
--      senkrecht : Zeile der Textur in Bit 31..25, darunter der Bruchteil
--      waagerecht: x in 31..26, y in 15..10, darunter die Bruchteile
--
-- Texturen laufen ueber einen Cache von 4 KB (128 Zeilen zu 32 Byte), bei
-- Treffern entsteht ein Bildpunkt je Takt. Der Bildspeicher (64000 Byte)
-- ist fuer den Prozessor les- und schreibbar, aber nur wenn busy = '0'.
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity DRAW is
    port(
        clk, rst : in  std_logic;
        push     : in  std_logic;
        wdata    : in  std_logic_vector(31 downto 0);
        full     : out std_logic;
        busy     : out std_logic;
        cm_we    : in  std_logic;                            -- Farbtabellen
        cm_addr  : in  std_logic_vector(11 downto 0);
        c_we     : in  std_logic;                            -- Bildspeicher fuer den Prozessor
        c_be     : in  std_logic_vector(3 downto 0);
        c_addr   : in  std_logic_vector(13 downto 0);
        c_q      : out std_logic_vector(31 downto 0);
        m_req    : out std_logic;                            -- acht Worte aus dem SDRAM
        m_addr   : out std_logic_vector(23 downto 0);
        m_gnt    : in  std_logic;
        m_rvalid, m_rlast : in std_logic;
        m_rdata  : in  std_logic_vector(31 downto 0);
        f_we     : out std_logic;                            -- zur Bildausgabe
        f_addr   : out std_logic_vector(14 downto 0);
        f_data   : out std_logic_vector(31 downto 0);
        page     : out std_logic;
        page_vis : in  std_logic                             -- sichtbare Seite
    );
end entity;

architecture rtl of DRAW is
    subtype w32 is std_logic_vector(31 downto 0);
    type q_t  is array (0 to 511) of w32;
    type cm_t is array (0 to 2303) of w32;
    type cd_t is array (0 to 1023) of w32;
    type ct_t is array (0 to 127) of std_logic_vector(13 downto 0);
    type fb_t is array (0 to 16383) of std_logic_vector(7 downto 0);
    signal q_ram : q_t;
    signal cm    : cm_t;
    signal cd    : cd_t;
    signal ct    : ct_t;
    attribute ramstyle : string;
    attribute ramstyle of ct : signal is "logic";           -- schneller als ein Speicherblock
    signal fb0, fb1, fb2, fb3 : fb_t;

    signal wp, rp : unsigned(9 downto 0) := (others => '0');
    signal cnt    : unsigned(9 downto 0);
    signal q_q    : w32 := (others => '0');
    -- naechster Auftrag
    signal fs     : integer range 0 to 5 := 0;
    signal n_ok   : std_logic := '0';
    signal n0, n1, n2, n3 : w32 := (others => '0');
    signal take, busy_c : std_logic;
    -- laufender Auftrag
    signal act, hor : std_logic := '0';
    signal src    : unsigned(25 downto 0) := (others => '0');
    signal cmap   : std_logic_vector(5 downto 0) := (others => '0');
    signal dst    : unsigned(15 downto 0) := (others => '0');
    signal num    : unsigned(8 downto 0) := (others => '0');
    signal pos, stp : unsigned(31 downto 0) := (others => '0');
    -- Fliessband: 1 Texturadresse, 2 Cache gelesen, 3 Farbe gelesen
    signal v1, v2, v3 : std_logic := '0';
    signal a1, a2 : unsigned(25 downto 0) := (others => '0');
    signal m1, m2 : std_logic_vector(5 downto 0) := (others => '0');
    signal d1, d2, d3 : unsigned(15 downto 0) := (others => '0');
    signal b3     : std_logic_vector(1 downto 0) := "00";
    signal cd_q, cm_q : w32 := (others => '0');
    signal ct_q   : std_logic_vector(13 downto 0) := (others => '0');
    signal cv_q   : std_logic := '0';
    signal cv     : std_logic_vector(127 downto 0) := (others => '0');
    signal hit, en : std_logic;
    signal ra     : unsigned(25 downto 0);
    signal cma    : unsigned(11 downto 0);
    signal texel, pix : std_logic_vector(7 downto 0);
    type st_t is (RUN, REQ, FILL, AGAIN);
    signal st     : st_t := RUN;
    signal fw     : unsigned(2 downto 0) := "000";
    signal fl_we  : std_logic;
    signal fl_a   : unsigned(9 downto 0);
    -- Kopieren
    signal cp, cp1 : std_logic := '0';
    signal ca, ca1 : unsigned(13 downto 0) := (others => '0');
    signal pg, pg_cp : std_logic := '0';
    signal fb_ra, fb_wa : unsigned(13 downto 0);
    signal fb_we  : std_logic_vector(3 downto 0);
    signal fb_d, fb_q : w32 := (others => '0');
begin
    cnt  <= wp - rp;
    busy_c <= '1' when cnt /= 0 or fs /= 0 or n_ok = '1' or act = '1' or v1 = '1' or v2 = '1' or v3 = '1' or cp = '1' or cp1 = '1' else '0';
    page <= pg;
    process(clk) begin
        if rising_edge(clk) then
            full <= '0'; if cnt > 496 then full <= '1'; end if;
            busy <= busy_c or push;                         -- gilt ab dem Takt nach dem Auftrag
        end if;
    end process;

    -- Warteschlange
    process(clk) begin
        if rising_edge(clk) then
            if push = '1' then q_ram(to_integer(wp(8 downto 0))) <= wdata; end if;
        end if;
    end process;
    process(clk) begin
        if rising_edge(clk) then q_q <= q_ram(to_integer(rp(8 downto 0))); end if;
    end process;
    process(clk) begin
        if rising_edge(clk) then
            if push = '1' then wp <= wp + 1; end if;
            case fs is
                when 0 => if n_ok = '0' and cnt >= 4 then rp <= rp + 1; fs <= 1; end if;
                when 1 => rp <= rp + 1; n0 <= q_q; fs <= 2;
                when 2 => rp <= rp + 1; n1 <= q_q; fs <= 3;
                when 3 => rp <= rp + 1; n2 <= q_q; fs <= 4;
                when others => n3 <= q_q; n_ok <= '1'; fs <= 0;
            end case;
            if take = '1' then n_ok <= '0'; end if;
            if rst = '1' then wp <= (others => '0'); rp <= (others => '0'); fs <= 0; n_ok <= '0'; end if;
        end if;
    end process;

    -- Texturen und Farbtabellen
    ra    <= a1 when st = RUN else a2;
    fl_we <= m_rvalid when st = FILL else '0';
    fl_a  <= a2(11 downto 5) & fw;
    process(clk) begin
        if rising_edge(clk) then
            if fl_we = '1' then cd(to_integer(fl_a)) <= m_rdata; end if;
        end if;
    end process;
    process(clk) begin
        if rising_edge(clk) then cd_q <= cd(to_integer(ra(11 downto 2))); end if;
    end process;
    process(clk) begin
        if rising_edge(clk) then
            if fl_we = '1' then ct(to_integer(a2(11 downto 5))) <= std_logic_vector(a2(25 downto 12)); end if;
        end if;
    end process;
    process(clk) begin
        if rising_edge(clk) then
            ct_q <= ct(to_integer(ra(11 downto 5)));
            cv_q <= cv(to_integer(ra(11 downto 5)));
        end if;
    end process;
    hit <= '1' when cv_q = '1' and ct_q = std_logic_vector(a2(25 downto 12)) else '0';
    en  <= '1' when st = RUN and (v2 = '0' or hit = '1') else '0';
    with a2(1 downto 0) select texel <= cd_q(7 downto 0) when "00", cd_q(15 downto 8) when "01", cd_q(23 downto 16) when "10", cd_q(31 downto 24) when others;
    cma <= unsigned(m2) & unsigned(texel(7 downto 2));
    process(clk) begin
        if rising_edge(clk) then
            if cm_we = '1' then cm(to_integer(unsigned(cm_addr))) <= wdata; end if;
        end if;
    end process;
    process(clk) begin
        if rising_edge(clk) then cm_q <= cm(to_integer(cma)); end if;
    end process;
    with b3 select pix <= cm_q(7 downto 0) when "00", cm_q(15 downto 8) when "01", cm_q(23 downto 16) when "10", cm_q(31 downto 24) when others;

    m_req  <= '1' when st = REQ else '0';
    m_addr <= std_logic_vector(a2(25 downto 5)) & "000";

    take <= '1' when n_ok = '1' and cp = '0' and cp1 = '0' and
                     ((n1(29) = '0' and (act = '0' or (en = '1' and num = 0))) or
                      (n1(29) = '1' and act = '0' and v1 = '0' and v2 = '0' and v3 = '0' and (n1(28) = '0' or page_vis = pg))) else '0';

    process(clk)
        variable o : unsigned(11 downto 0);
    begin
        if rising_edge(clk) then
            -- Fliessband
            v3 <= v2 and en;
            if en = '1' then
                d3 <= d2; b3 <= texel(1 downto 0);
                v2 <= v1; a2 <= a1; m2 <= m1; d2 <= d1;
                v1 <= act;
                if hor = '1' then o := pos(15 downto 10) & pos(31 downto 26); else o := "00000" & pos(31 downto 25); end if;
                a1 <= src + o; m1 <= cmap; d1 <= dst;
                if act = '1' then
                    pos <= pos + stp; num <= num - 1;
                    if hor = '1' then dst <= dst + 1; else dst <= dst + 320; end if;
                    if num = 0 then act <= '0'; end if;
                end if;
            end if;
            -- fehlende Zeile holen
            case st is
                when RUN   => if v2 = '1' and hit = '0' then st <= REQ; end if; fw <= "000";
                when REQ   => if m_gnt = '1' then st <= FILL; end if;
                when FILL  =>
                    if m_rvalid = '1' then
                        fw <= fw + 1;
                        if m_rlast = '1' then cv(to_integer(a2(11 downto 5))) <= '1'; st <= AGAIN; end if;
                    end if;
                when AGAIN => st <= RUN;
            end case;
            -- naechster Auftrag
            cp1 <= cp; ca1 <= ca;
            if cp = '1' then
                ca <= ca + 1;
                if ca = 15999 then cp <= '0'; pg <= not pg; end if;
            end if;
            if take = '1' then
                src <= unsigned(n0(25 downto 0)); cmap <= n0(31 downto 26);
                dst <= unsigned(n1(15 downto 0)); num <= unsigned(n1(24 downto 16)); hor <= n1(28);
                pos <= unsigned(n2); stp <= unsigned(n3);
                if n1(29) = '0' then act <= '1';
                elsif n1(28) = '0' then cv <= (others => '0');
                else cp <= '1'; ca <= (others => '0'); pg_cp <= pg; end if;
            end if;
            if rst = '1' then
                act <= '0'; v1 <= '0'; v2 <= '0'; v3 <= '0'; st <= RUN; cv <= (others => '0'); cp <= '0'; cp1 <= '0'; pg <= '0';
            end if;
        end if;
    end process;

    -- Bildspeicher
    fb_wa <= d3(15 downto 2) when v3 = '1' else unsigned(c_addr);
    fb_d  <= pix & pix & pix & pix when v3 = '1' else wdata;
    fb_ra <= ca when cp = '1' else unsigned(c_addr);
    process(all) begin
        fb_we <= "0000";
        if v3 = '1' then fb_we(to_integer(d3(1 downto 0))) <= '1';
        elsif c_we = '1' then fb_we <= c_be; end if;
    end process;
    process(clk) begin if rising_edge(clk) then if fb_we(0) = '1' then fb0(to_integer(fb_wa)) <= fb_d(7 downto 0); end if; end if; end process;
    process(clk) begin if rising_edge(clk) then if fb_we(1) = '1' then fb1(to_integer(fb_wa)) <= fb_d(15 downto 8); end if; end if; end process;
    process(clk) begin if rising_edge(clk) then if fb_we(2) = '1' then fb2(to_integer(fb_wa)) <= fb_d(23 downto 16); end if; end if; end process;
    process(clk) begin if rising_edge(clk) then if fb_we(3) = '1' then fb3(to_integer(fb_wa)) <= fb_d(31 downto 24); end if; end if; end process;
    process(clk) begin if rising_edge(clk) then
        fb_q <= fb3(to_integer(fb_ra)) & fb2(to_integer(fb_ra)) & fb1(to_integer(fb_ra)) & fb0(to_integer(fb_ra));
    end if; end process;
    c_q <= fb_q;
    f_we <= cp1; f_data <= fb_q; f_addr <= (not pg_cp) & std_logic_vector(ca1);
end architecture;
