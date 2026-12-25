-- Testbench fuer SD_FILE: laedt die Datei, aendert ein Byte, speichert.
-- EXPECT: erwarteter status nach dem Lesen (siehe SD_FILE); bei 6 wird die
-- Datei angelegt, danach muss EXPECT2 gelten
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_sd_file is
    generic(IMG : string := "x.txt"; CTYPE : integer := 2; EXPECT : integer := 2; EXPECT2 : integer := 2; WR_FAILS : integer := 0; WP : integer := 0);
end entity;

architecture sim of tb_sd_file is
    signal clk, rst : std_logic := '1';
    signal cdn, pwrn, csn, sck, mosi, miso, wpin : std_logic := '1';
    signal status : integer range 0 to 8;
    signal rd_we, rd_end, loaded, save, create : std_logic := '0';
    signal rd_addr, wr_addr : integer range 0 to 511;
    signal rd_data, wr_data : std_logic_vector(7 downto 0);
    type ram_t is array (0 to 511) of std_logic_vector(7 downto 0);
    signal ram : ram_t := (others => x"00");
    signal n_wr, last_wr, n_load : integer := 0;
    signal done : boolean := false;
begin
    clk <= not clk after 19864 ps when not done;
    rst <= '0' after 1 us;
    wpin <= '1' when WP = 1 else '0';
    DUT: entity work.SD_FILE generic map(FILE_NAME => "SPINNENNHIG", PWR_WAIT => 2000)
        port map(clk => clk, rst => rst, SD_CDn => cdn, SD_WP => wpin, SD_PWRn => pwrn, SD_CSn => csn, SD_CLK => sck,
                 SD_MOSI => mosi, SD_MISO => miso, status => status, rd_we => rd_we, rd_addr => rd_addr,
                 rd_data => rd_data, rd_end => rd_end, fmt_ok => '1', loaded => loaded, save => save, create => create,
                 wr_addr => wr_addr, wr_data => wr_data);
    CARD: entity work.SD_CARD_SIM generic map(IMG => IMG, OUT_FILE => IMG & ".out", CTYPE => CTYPE, WR_FAILS => WR_FAILS)
        port map(PWRn => pwrn, CSn => csn, SCK => sck, MOSI => mosi, MISO => miso, n_wr => n_wr, last_wr => last_wr);
    process(clk) begin
        if rising_edge(clk) then
            if rd_we = '1' then ram(rd_addr) <= rd_data; end if;
            if loaded = '1' then n_load <= n_load + 1; end if;
            wr_data <= ram(wr_addr);
            if create = '1' then wr_data <= std_logic_vector(to_unsigned(32 + wr_addr mod 64, 8)); end if;
            if wr_addr = 35 then wr_data <= x"58"; end if;  -- X
        end if;
    end process;
    process
        procedure pulse is begin
            wait until rising_edge(clk); save <= '1'; wait until rising_edge(clk); save <= '0';
        end procedure;
    begin
        wait for 100 us;
        assert status = 0 report "Status ohne Karte" severity error;
        cdn <= '0';
        wait until status >= 2 for 2 sec;
        assert status = EXPECT report "Status " & integer'image(status) & " statt " & integer'image(EXPECT) severity error;
        pulse;
        wait for 3 us;
        if EXPECT = 2 then
            assert n_load = 1 report "nicht geladen" severity error;
            if status /= 2 then wait until status = 2 for 2 sec; end if;
            if n_wr = 0 then wait until n_wr = 1 for 300 ms; end if;
            wait for 1 ms;
            assert n_wr = 1 and status = 2 and n_load = 1 report "Speichern fehlgeschlagen" severity error;
        elsif EXPECT = 6 then
            -- fertig, wenn der Status 25 ms lang feststeht
            loop
                wait until status = 1 for 25 ms;
                exit when status /= 1;
                wait until status /= 1 for 3 sec;
                exit when status = 1;
            end loop;
            assert status = EXPECT2 report "nach dem Anlegen Status " & integer'image(status) severity error;
            if EXPECT2 = 2 then
                assert n_wr >= 4 and n_load = 0 report "nicht angelegt" severity error;
                pulse; wait for 3 us;
                if status /= 2 then wait until status = 2 for 1 sec; end if;
                wait for 1 ms;
                assert status = 2 report "zweites Speichern" severity error;
            else assert n_wr = 0 report "geschrieben trotz voller Karte" severity error; end if;
        else
            wait for 20 ms;
            assert n_wr = 0 report "geschrieben, obwohl verboten" severity error;
        end if;
        cdn <= '1'; wait for 200 us;
        assert status = 0 and pwrn = '1' report "Karte gezogen nicht erkannt" severity error;
        report "fertig: Status " & integer'image(EXPECT) & ", geschrieben " & integer'image(n_wr) & ", Sektor " & integer'image(last_wr) & " bei " & time'image(now);
        done <= true; std.env.stop; wait;
    end process;
end architecture;
