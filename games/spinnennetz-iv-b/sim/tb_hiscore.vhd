-- Testbench fuer die Bestenliste im ganzen Spiel, mit SD-Karte:
-- spielen, GAME OVER, Name eingeben, speichern, Reset, wieder laden.
-- Zeichnet drei Bilder als PPM auf. Aufruf ueber test_hiscore.py.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_hiscore is
    generic(IMG : string := "x.txt"; NEU : boolean := false);
end entity;

architecture sim of tb_hiscore is
    signal clk16, rstc : std_logic := '0';
    signal rstn : std_logic := '1';
    signal rxd  : std_logic := '1';
    signal cfg  : std_logic_vector(1 to 10) := (others => '1');
    signal vr, vg, vb : std_logic_vector(9 downto 0);
    signal hs, vs, pclk, l4 : std_logic;
    signal cdn : std_logic := '0';
    signal pwrn, csn, sck, mosi, miso : std_logic;
    signal n_wr, last_wr : integer;
    signal done : boolean := false;
    constant BIT_T : time := 128 us;
begin
    clk16 <= not clk16 after 31250 ps when not done;
    DUT: entity work.SPINNENNETZ_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 20, START_LIVES => 1, SD_PWR_WAIT => 2000)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => rstn, CONFIG => cfg,
                 V_R => vr, V_G => vg, V_B => vb, V_HSYNC => hs, V_VSYNC => vs, VDAC_CLK => pclk,
                 KEYB_RxD => rxd, KEYB_TxD => open,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 SDC1_CDn => cdn, SDC1_WP => '0', SDC1_MISO => miso, SDC1_PWRn => pwrn, SDC1_CSn => csn,
                 SDC1_CLK => sck, SDC1_MOSI => mosi,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4);
    CARD: entity work.SD_CARD_SIM generic map(IMG => IMG, OUT_FILE => IMG & ".out", CTYPE => 2)
        port map(PWRn => pwrn, CSn => csn, SCK => sck, MOSI => mosi, MISO => miso, n_wr => n_wr, last_wr => last_wr);

    process
        alias hold     is << signal .tb_hiscore.DUT.sim_hold : std_logic >>;
        alias hs_entry is << signal .tb_hiscore.DUT.hs_entry : std_logic >>;
        alias hs_show  is << signal .tb_hiscore.DUT.hs_show  : std_logic >>;
        alias msg_big  is << signal .tb_hiscore.DUT.msg_big  : integer range 0 to 15 >>;
        alias score    is << signal .tb_hiscore.DUT.hs_score : std_logic_vector(23 downto 0) >>;
        variable n0, nk : integer := 0;
        variable want : integer := 2;
        variable pts : std_logic_vector(23 downto 0);
        alias status   is << signal .tb_hiscore.DUT.I_HISCORE.status : integer range 0 to 8 >>;
        alias frame    is << signal .tb_hiscore.DUT.frame_tick : std_logic >>;
        procedure send(b : std_logic_vector(7 downto 0)) is
        begin
            rxd <= '0'; wait for BIT_T;
            for i in 0 to 7 loop rxd <= b(i); wait for BIT_T; end loop;
            rxd <= '1'; wait for BIT_T;
        end procedure;
        procedure key(k : std_logic_vector(7 downto 0)) is
        begin
            send(k); send(k or x"80"); wait for 1 ms;
        end procedure;
        -- Buchstaben mit der Maus waehlen: 24 Schritte = ein Buchstabe
        -- (eine Taste wuerde sich bei SIM_FAST_TICK sofort wiederholen)
        procedure turn(dx : std_logic_vector(7 downto 0)) is
        begin
            send(x"F8"); send(dx); send(x"00"); wait for 200 us;
        end procedure;
        procedure capture(name : string) is
            file f : text;
            variable l : line;
            variable n : integer := 0;
        begin
            hold <= '1';
            file_open(f, name, write_mode);
            write(l, string'("P3 640 480 255")); writeline(f, l);
            wait until vs = '0'; wait until vs = '1';
            while n < 640 * 480 loop
                wait until rising_edge(pclk);
                if vb(9) = '1' then
                    write(l, to_integer(unsigned(vr(7 downto 0)))); write(l, ' ');
                    write(l, to_integer(unsigned(vg(7 downto 0)))); write(l, ' ');
                    write(l, to_integer(unsigned(vb(7 downto 0)))); writeline(f, l);
                    n := n + 1;
                end if;
            end loop;
            file_close(f); hold <= '0';
        end procedure;
    begin
        wait for 1 us; rstc <= '1';
        wait until l4 = '0';
        if NEU then want := 6; end if;
        if status /= want then wait until status = want for 100 ms; end if;
        assert status = want report "Karte: Status " & integer'image(status) severity error;
        -- Titelbild: nach halber Leerlaufzeit kommt die Liste
        if hs_show = '0' then wait until hs_show = '1' for 40 ms; end if;
        wait for 1 us;
        assert hs_show = '1' and msg_big = 0 report "keine Liste nach dem Titelbild" severity error;
        send(x"39"); wait for 200 us;
        assert hs_show = '0' and msg_big /= 1 report "Spiel startet nicht" severity error;
        -- Dauerfeuer bis zum ersten Treffer, danach nur noch eine Taste ohne
        -- Wirkung, damit keine Vorfuehrung beginnt
        if unsigned(score) = 0 then wait until unsigned(score) > 0 for 400 ms; end if;
        send(x"B9");
        while msg_big /= 1 and nk < 1500 loop
            send(x"44"); send(x"C4"); nk := nk + 1;
        end loop;
        assert msg_big = 1 report "kein GAME OVER" severity error;
        pts := score;
        report "GAME OVER mit " & to_hstring(pts) & " Punkten bei " & time'image(now);
        wait until hs_entry = '1' for 20 ms;
        assert hs_entry = '1' report "keine Eingabe" severity error;
        wait for 2 ms;
        key(x"4D");                -- mindestens ein Schritt nach rechts
        key(x"39");
        key(x"4B");
        capture("eingabe.ppm");
        key(x"39");
        turn(x"18"); turn(x"18");  -- mit der Maus zwei weiter
        assert n_wr = 0 and hs_entry = '1' report "zu frueh gespeichert" severity error;
        key(x"39");
        assert hs_entry = '0' and msg_big /= 1 report "Eingabe nicht beendet" severity error;
        -- gespeichert, wenn 20 ms lang nichts mehr geschrieben wird
        loop
            n0 := n_wr; wait for 20 ms; exit when n_wr = n0;
        end loop;
        assert status = 2 report "Status nach dem Speichern " & integer'image(status) severity error;
        if NEU then assert n_wr >= 5 report "nicht angelegt" severity error;
        else assert n_wr = 1 report "nicht genau einmal gespeichert" severity error; end if;
        report "PUNKTE " & to_hstring(pts);
        -- Reset, Liste kommt wieder von der Karte
        rstn <= '0'; wait for 10 us; rstn <= '1';
        wait until status = 2 for 200 ms;
        wait until hs_show = '1' for 60 ms;
        capture("geladen.ppm");
        -- Karte ziehen
        cdn <= '1'; wait for 200 us;
        assert status = 0 report "Karte gezogen nicht erkannt" severity error;
        assert n_wr = n0 report "nach dem Reset geschrieben" severity error;
        report "fertig bei " & time'image(now);
        done <= true; std.env.stop; wait;
    end process;
end architecture;
