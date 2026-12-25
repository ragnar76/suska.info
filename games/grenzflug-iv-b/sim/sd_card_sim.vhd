------------------------------------------------------------------------
-- Nur Simulation: SD-Karte im SPI-Modus. Der Inhalt kommt aus einer
-- Textdatei mit den belegten Sektoren (mach_sdtest.py), alle anderen
-- Sektoren sind 0. Geschriebene Sektoren landen in OUT_FILE.
-- CTYPE: 0 = SDSC Version 1, 1 = SDSC Version 2, 2 = SDHC
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity SD_CARD_SIM is
    generic(IMG : string; OUT_FILE : string; CTYPE : integer := 2; WR_FAILS : integer := 0);
    port(
        PWRn, CSn, SCK, MOSI : in std_logic;
        MISO  : out std_logic := '1';
        n_wr  : out integer := 0;    -- geschriebene Sektoren
        last_wr : out integer := -1
    );
end entity;

architecture sim of SD_CARD_SIM is
begin
    process
        type sec_t is array (0 to 511) of integer range 0 to 255;
        type mem_t is array (natural range <>) of sec_t;
        type adr_t is array (natural range <>) of integer;
        variable mem  : mem_t(0 to 1023);
        variable adr  : adr_t(0 to 1023);
        variable n    : integer := 0;
        file f        : text;
        variable l    : line;
        variable v    : integer;
        type buf_t is array (0 to 1099) of std_logic_vector(7 downto 0);
        variable q    : buf_t;           -- Antwortbytes
        variable qh, qt : integer := 0;
        variable rx, tx : std_logic_vector(7 downto 0);
        variable cmd  : std_logic_vector(47 downto 0);
        variable cn   : integer := 0;
        variable idle, app, init : boolean := false;
        variable acmd, wn, wcnt, fails, hit, idx : integer := 0;
        variable wsec : sec_t;
        variable wadr : integer := 0;
        variable wst  : integer := 0;    -- 0 nichts, 1 wartet auf Token, 2 Daten
        variable a    : integer;

        procedure put(b : std_logic_vector(7 downto 0)) is
        begin q(qt) := b; qt := qt + 1; end procedure;
        procedure find(s : integer) is
        begin
            hit := -1;
            for i in 0 to n - 1 loop if adr(i) = s then hit := i; exit; end if; end loop;
        end procedure;
        impure function r1 return std_logic_vector is
        begin if init then return x"00"; else return x"01"; end if; end function;
        impure function sector(x : std_logic_vector(31 downto 0)) return integer is
        begin
            if CTYPE = 2 then return to_integer(unsigned(x(30 downto 0)));
            else
                assert x(8 downto 0) = "000000000" report "Adresse nicht auf Sektorgrenze" severity error;
                return to_integer(unsigned(x(31 downto 9)));
            end if;
        end function;
    begin
        file_open(f, IMG, read_mode);
        while not endfile(f) loop
            readline(f, l); read(l, adr(n));
            for i in 0 to 511 loop read(l, v); mem(n)(i) := v; end loop;
            n := n + 1;
        end loop;
        file_close(f);

        loop
            tx := x"FF"; 
            -- ein Byte
            for i in 7 downto 0 loop
                if i = 7 then
                    if qh < qt then tx := q(qh); qh := qh + 1; end if;
                    MISO <= tx(7);
                end if;
                wait until rising_edge(SCK) or CSn = '1' or PWRn = '1';
                exit when CSn = '1' or PWRn = '1';
                rx(i) := MOSI;
                wait until falling_edge(SCK) or CSn = '1' or PWRn = '1';
                exit when CSn = '1' or PWRn = '1';
                if i > 0 then MISO <= tx(i - 1) after 14 ns; end if;
            end loop;
            if PWRn = '1' then
                idle := false; init := false; acmd := 0; MISO <= '1'; qh := 0; qt := 0; cn := 0; wst := 0;
                wait until PWRn = '0';
                next;
            end if;
            if CSn = '1' then
                assert wst = 0 report "Schreiben abgebrochen" severity error;
                MISO <= '1'; qh := 0; qt := 0; cn := 0; wst := 0;
                wait until CSn = '0' or PWRn = '1';
                next;
            end if;
            if qh = qt then qh := 0; qt := 0; end if;

            if wst = 1 then
                if rx = x"FE" then wst := 2; wcnt := 0; end if;
            elsif wst = 2 then
                if wcnt < 512 then wsec(wcnt) := to_integer(unsigned(rx)); end if;
                wcnt := wcnt + 1;
                if wcnt = 514 then
                    wst := 0;
                    if fails < WR_FAILS then
                        fails := fails + 1; put(x"0D");
                    else
                        put(x"05");
                        for i in 1 to 40 loop put(x"00"); end loop;
                        find(wadr);
                        if hit < 0 then hit := n; adr(n) := wadr; n := n + 1; end if;
                        mem(hit) := wsec;
                        wn := wn + 1; n_wr <= wn; last_wr <= wadr;
                        file_open(f, OUT_FILE, append_mode);
                        write(l, wadr);
                        for i in 0 to 511 loop write(l, ' '); write(l, wsec(i)); end loop;
                        writeline(f, l); file_close(f);
                    end if;
                end if;
            elsif cn = 0 then
                if rx(7 downto 6) = "01" then cmd(47 downto 40) := rx; cn := 1; end if;
            else
                cmd(47 - 8 * cn downto 40 - 8 * cn) := rx; cn := cn + 1;
                if cn = 6 then
                    cn := 0;
                    put(x"FF");
                    idx := to_integer(unsigned(cmd(45 downto 40)));
                    assert idle or idx = 0 report "Kommando vor CMD0" severity error;
                    case idx is
                        when 0 =>
                            assert cmd(7 downto 0) = x"95" report "CRC CMD0" severity error;
                            idle := true; init := false; acmd := 0; put(x"01");
                        when 8 =>
                            assert cmd(7 downto 0) = x"87" report "CRC CMD8" severity error;
                            if CTYPE = 0 then put(x"05");
                            else put(x"01"); put(x"00"); put(x"00"); put(x"01"); put(x"AA"); end if;
                        when 55 => put(r1);
                        when 41 =>
                            assert app report "CMD41 ohne CMD55" severity error;
                            acmd := acmd + 1;
                            if acmd >= 4 and (CTYPE < 2 or cmd(38) = '1') then init := true; end if;
                            put(r1);
                        when 58 =>
                            put(r1);
                            if CTYPE = 2 then put(x"C0"); else put(x"80"); end if;
                            put(x"FF"); put(x"80"); put(x"00");
                        when 16 =>
                            assert cmd(39 downto 8) = x"00000200" report "Blockgroesse" severity error;
                            put(r1);
                        when 17 =>
                            assert init report "Lesen vor Initialisierung" severity error;
                            put(x"00");
                            for i in 1 to 6 loop put(x"FF"); end loop;
                            put(x"FE");
                            a := sector(cmd(39 downto 8)); find(a);
                            for i in 0 to 511 loop
                                if hit < 0 then put(x"00");
                                else put(std_logic_vector(to_unsigned(mem(hit)(i), 8))); end if;
                            end loop;
                            put(x"12"); put(x"34");
                        when 24 =>
                            wadr := sector(cmd(39 downto 8)); wst := 1; put(x"00");
                        when others => put(x"04");
                    end case;
                    app := idx = 55;
                end if;
            end if;
        end loop;
    end process;
end architecture;
