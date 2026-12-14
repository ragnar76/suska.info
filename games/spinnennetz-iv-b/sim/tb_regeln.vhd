-- Kurze Testbench fuer die Regeln am Rand (GHDL, VHDL-2008), SIM_FAST_TICK.
-- Prueft:
--   - zweistufiges Netzbeben: erst alle Gegner, dann genau einer
--     (bevorzugt einer am Rand), danach nichts mehr
--   - sofortiger Biss: landet ein springender Gegner in der Bahn der
--     Spinne, ist im selben Takt ein Leben weg
--   - Wellenende: Gegner am Rand blockieren das Ende nicht
--   - Treffer im Sprung: Dauerfeuer erwischt einen springenden Gegner
-- Die Spinne bleibt dabei in ihrer Bahn stehen und feuert im dritten Teil
-- dauernd.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_regeln is
end entity;

architecture sim of tb_regeln is
    signal clk16 : std_logic := '0';
    signal rstc  : std_logic := '0';
    signal cfg   : std_logic_vector(1 to 10) := (others => '1');
    signal rxd   : std_logic := '1';
    signal txd   : std_logic;
    signal l4    : std_logic;
    signal done  : boolean := false;
    signal n_bite, n_jkill, n_wrim, n_stuck : integer := 0;
    constant BIT_T : time := 128 us;

    function popcount(v : std_logic_vector) return integer is
        variable n : integer := 0;
    begin
        for i in v'range loop if v(i) = '1' then n := n + 1; end if; end loop;
        return n;
    end function;
begin
    clk16 <= not clk16 after 31250 ps when not done;

    DUT: entity work.SPINNENNETZ_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 60, START_LIVES => 7)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => open, V_G => open, V_B => open, V_HSYNC => open, V_VSYNC => open, VDAC_CLK => open,
                 KEYB_RxD => rxd, KEYB_TxD => txd,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4);

    -- Beobachter: jeden Takt
    P_MON: process
        alias clk       is << signal .tb_regeln.DUT.clk       : std_logic >>;
        alias e_on      is << signal .tb_regeln.DUT.e_on      : std_logic_vector(0 to 11) >>;
        alias e_rim     is << signal .tb_regeln.DUT.e_rim     : std_logic_vector(0 to 11) >>;
        alias e_jmp     is << signal .tb_regeln.DUT.e_jmp     : std_logic_vector(0 to 11) >>;
        alias die_tmr   is << signal .tb_regeln.DUT.die_tmr   : integer range 0 to 127 >>;
        alias clear_tmr is << signal .tb_regeln.DUT.clear_tmr : integer range 0 to 127 >>;
        alias ready_tmr is << signal .tb_regeln.DUT.ready_tmr : integer range 0 to 127 >>;
        alias to_spawn  is << signal .tb_regeln.DUT.to_spawn  : integer range 0 to 63 >>;
        alias over      is << signal .tb_regeln.DUT.over      : std_logic >>;
        alias dbg_jkill is << signal .tb_regeln.DUT.dbg_jkill : std_logic >>;
        alias e_atpl    is << signal .tb_regeln.DUT.e_atpl    : std_logic_vector(0 to 11) >>;
        variable jmp_old : std_logic_vector(0 to 11) := (others => '0');
        variable clr_old, die_old : integer := 0;
        variable stuck : integer := 0;
        variable kill_old : std_logic := '0';
    begin
        wait until rising_edge(clk);
        wait for 1 ns;
        -- Landung in der Bahn der Spinne: im selben Takt ein Leben weg
        for i in 0 to 11 loop
            if jmp_old(i) = '1' and e_jmp(i) = '0' and e_atpl(i) = '1' and die_old = 0 then
                assert die_tmr /= 0 report "Gegner landet bei der Spinne, aber kein sofortiger Biss" severity error;
                if die_tmr /= 0 then n_bite <= n_bite + 1; end if;
            end if;
        end loop;
        -- Treffer im Sprung
        if dbg_jkill = '1' and kill_old = '0' then n_jkill <= n_jkill + 1; end if;
        -- Wellenende mit Gegnern am Rand
        if clr_old = 0 and clear_tmr /= 0 and (e_on and e_rim) /= (e_on'range => '0') then
            n_wrim <= n_wrim + 1;
        end if;
        -- nichts mehr im Netz, nichts kommt nach: die Welle muss gleich enden
        if over = '0' and die_tmr = 0 and clear_tmr = 0 and ready_tmr = 0 and to_spawn = 0 and
           (e_on and not e_rim) = (e_on'range => '0') then
            stuck := stuck + 1;
            if stuck = 3000 then n_stuck <= n_stuck + 1; end if;
        else
            stuck := 0;
        end if;
        jmp_old := e_jmp; clr_old := clear_tmr; die_old := die_tmr; kill_old := dbg_jkill;
    end process;

    P_MAIN: process
        procedure send(b : std_logic_vector(7 downto 0)) is
        begin
            rxd <= '0'; wait for BIT_T;
            for i in 0 to 7 loop rxd <= b(i); wait for BIT_T; end loop;
            rxd <= '1'; wait for BIT_T;
        end procedure;
        alias over      is << signal .tb_regeln.DUT.over      : std_logic >>;
        alias ready_tmr is << signal .tb_regeln.DUT.ready_tmr : integer range 0 to 127 >>;
        alias e_on      is << signal .tb_regeln.DUT.e_on      : std_logic_vector(0 to 11) >>;
        alias e_rim     is << signal .tb_regeln.DUT.e_rim     : std_logic_vector(0 to 11) >>;
        alias quake_n   is << signal .tb_regeln.DUT.quake_n   : integer range 0 to 2 >>;
        alias wave      is << signal .tb_regeln.DUT.wave      : integer range 1 to 99 >>;
        alias die_tmr   is << signal .tb_regeln.DUT.die_tmr   : integer range 0 to 127 >>;
        alias clear_tmr is << signal .tb_regeln.DUT.clear_tmr : integer range 0 to 127 >>;
        alias q_sel     is << signal .tb_regeln.DUT.q_sel     : integer range 0 to 12 >>;
        alias dbg_qn    is << signal .tb_regeln.DUT.dbg_qn    : integer range 0 to 15 >>;
        alias dbg_qk    is << signal .tb_regeln.DUT.dbg_qk    : integer range 0 to 15 >>;
        alias dbg_qrim  is << signal .tb_regeln.DUT.dbg_qrim  : std_logic >>;
        variable before, gone, rim0 : std_logic_vector(0 to 11);
        variable t0 : time;
        variable l0 : integer;
        alias lives     is << signal .tb_regeln.DUT.lives     : integer range 0 to 7 >>;
    begin
        wait for 1 us;
        rstc <= '1';
        wait until l4 = '0';
        wait for 50 us;
        send(x"39"); wait for 100 us; send(x"B9");
        wait until ready_tmr = 0 for 20 ms;
        report "Spiel gestartet bei " & time'image(now);

        -- 1. Netzbeben: alle Gegner, die da waren
        wait until popcount(e_on) >= 2 and ready_tmr = 0 and die_tmr = 0 for 100 ms;
        before := e_on;
        send(x"30");
        wait until quake_n /= 2 for 3 ms;
        wait for 100 us;
        send(x"B0");
        assert quake_n = 1 report "erstes Netzbeben nicht ausgeloest" severity error;
        assert dbg_qn >= 1 and dbg_qk = dbg_qn report "erstes Netzbeben laesst Gegner uebrig" severity error;
        report "erstes Netzbeben: " & integer'image(dbg_qk) & " von " & integer'image(dbg_qn) & " Gegnern weg";

        -- 2. Netzbeben: genau einer, bevorzugt am Rand (bis zu 5 Versuche,
        -- falls gerade ein Leben verloren geht)
        for k in 1 to 5 loop
            wait until (e_on and e_rim) /= (e_on'range => '0') and popcount(e_on) >= 2 and
                       die_tmr = 0 and ready_tmr = 0 and clear_tmr = 0 for 100 ms;
            before := e_on; rim0 := e_on and e_rim; l0 := lives;
            send(x"30");
            wait until quake_n = 0 for 3 ms;
            wait for 100 us;
            send(x"B0");
            exit when quake_n = 0;
            report "Versuch " & integer'image(k) & ": zweites Netzbeben nicht ausgeloest (die_tmr " &
                   integer'image(die_tmr) & ", q_sel " & integer'image(q_sel) & ", Leben " & integer'image(l0) & " -> " & integer'image(lives) & ")";
        end loop;
        assert quake_n = 0 report "zweites Netzbeben nicht ausgeloest" severity error;
        assert dbg_qk = 1 report "zweites Netzbeben erledigt " & integer'image(dbg_qk) & " statt einen" severity error;
        assert dbg_qrim = '1' report "zweites Netzbeben trifft nicht den Gegner am Rand" severity error;
        report "zweites Netzbeben: " & integer'image(dbg_qk) & " von " & integer'image(dbg_qn) & " Gegnern weg, Opfer am Rand: " & std_logic'image(dbg_qrim);
        before := e_on;
        send(x"30"); send(x"B0");
        wait for 200 us;
        assert quake_n = 0 report "Netzbeben-Zaehler falsch" severity error;

        -- 3. Dauerfeuer, Spinne bleibt stehen: Treffer im Sprung, sofortiger
        -- Biss und Wellenende mit Gegnern am Rand abwarten
        send(x"39");
        t0 := now;
        while (n_bite = 0 or n_wrim = 0 or n_jkill = 0) and now - t0 < 500 ms loop
            if over = '1' then
                send(x"B9"); wait for 10 ms; send(x"39");
            end if;
            wait for 1 ms;
        end loop;
        send(x"B9");
        report "Dauerfeuer: Treffer im Sprung " & integer'image(n_jkill) & ", sofortige Bisse " & integer'image(n_bite) &
               ", Wellenenden mit Randgegnern " & integer'image(n_wrim) & ", Welle " & integer'image(wave) & " bei " & time'image(now);
        assert n_jkill > 0 report "kein Gegner im Sprung getroffen" severity error;
        assert n_bite > 0 report "kein sofortiger Biss beobachtet" severity error;
        assert n_wrim > 0 report "kein Wellenende mit Gegnern am Rand beobachtet" severity error;
        assert n_stuck = 0 report "Welle haengt ohne Gegner im Netz" severity error;
        report "fertig";
        done <= true;
        std.env.stop;
        wait;
    end process;
end architecture;
