-- Testbench fuer Spinnennetz (GHDL, VHDL-2008).
-- Zwei Instanzen mit SIM_FAST_TICK (Spieltakt pro Zeile):
--   DUT : nur ueber den AVR-Eingang gesteuert, START_LIVES = 2. Prueft
--         Titelbild, Start mit der Leertaste, Cursortasten, Maus, Driving
--         Controller (eine Raste = eine Bahn, links drehen = gegen den
--         Uhrzeigersinn), Treffer mit Dauerfeuer, dass Schuesse an einem
--         gepanzerten Gegner am Rand abprallen und das Netzbeben ihn
--         erledigt (dafuer mit sim_hold ein Spieltakt je Bild), ein verlorenes
--         Leben, GAME OVER, danach die Vorfuehrung und Feuer in der
--         Vorfuehrung. Am Ende: laengste Zeichenzeit eines Bildes.
--   AUTO: IDLE_SEC = 1, geht von selbst in die Vorfuehrung. Prueft, dass
--         der Computer Punkte macht und die Vorfuehrung irgendwann endet.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_spinnennetz is
end entity;

architecture sim of tb_spinnennetz is
    signal clk16 : std_logic := '0';
    signal rstc  : std_logic := '0';
    signal cfg   : std_logic_vector(1 to 10) := (others => '1');
    signal rxd   : std_logic := '1';
    signal txd, txd2 : std_logic;
    signal l3, l4, l4b : std_logic;
    signal done  : boolean := false;
    signal auto_ok : boolean := false;
    signal ev_hit : boolean := false;
    signal n_clang : integer := 0;     -- Abpraller bisher
    signal arm_idx : integer := -1;  -- gepanzerter Gegner in der Bahn der Spinne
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
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 60, START_LIVES => 2)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => open, V_G => open, V_B => open, V_HSYNC => open, V_VSYNC => open, VDAC_CLK => open,
                 KEYB_RxD => rxd, KEYB_TxD => txd,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => l3, LED4 => l4);

    AUTO: entity work.SPINNENNETZ_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 1)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => open, V_G => open, V_B => open, V_HSYNC => open, V_VSYNC => open, VDAC_CLK => open,
                 KEYB_RxD => '1', KEYB_TxD => txd2,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4b);

    -- Treffer (Ton 1 oder 2) und Abpraller (Ton 10) im DUT mitschreiben
    P_EV: process
        alias clk       is << signal .tb_spinnennetz.DUT.clk       : std_logic >>;
        alias snd_start is << signal .tb_spinnennetz.DUT.snd_start : std_logic >>;
        alias snd_id    is << signal .tb_spinnennetz.DUT.snd_id    : integer range 0 to 15 >>;
        alias e_atpl    is << signal .tb_spinnennetz.DUT.e_atpl    : std_logic_vector(0 to 11) >>;
        variable a : integer;
    begin
        wait until rising_edge(clk);
        if snd_start = '1' and (snd_id = 1 or snd_id = 2) then ev_hit <= true; end if;
        if snd_start = '1' and snd_id = 10 then n_clang <= n_clang + 1; end if;
        a := -1;
        for j in 0 to 11 loop
            if e_atpl(j) = '1' then a := j; end if;
        end loop;
        arm_idx <= a;
    end process;

    P_MAIN: process
        procedure send(b : std_logic_vector(7 downto 0)) is
        begin
            rxd <= '0'; wait for BIT_T;
            for i in 0 to 7 loop rxd <= b(i); wait for BIT_T; end loop;
            rxd <= '1'; wait for BIT_T;
        end procedure;
        variable sc0, p0, l0, aj, c0 : integer;
        alias hold      is << signal .tb_spinnennetz.DUT.sim_hold  : std_logic >>;
        alias pl        is << signal .tb_spinnennetz.DUT.pl        : integer range 0 to 15 >>;
        alias over      is << signal .tb_spinnennetz.DUT.over      : std_logic >>;
        alias msg_big   is << signal .tb_spinnennetz.DUT.msg_big   : integer range 0 to 15 >>;
        alias score     is << signal .tb_spinnennetz.DUT.score     : integer range 0 to 999999 >>;
        alias lives     is << signal .tb_spinnennetz.DUT.lives     : integer range 0 to 7 >>;
        alias ready_tmr is << signal .tb_spinnennetz.DUT.ready_tmr : integer range 0 to 127 >>;
        alias e_on      is << signal .tb_spinnennetz.DUT.e_on      : std_logic_vector(0 to 11) >>;
        alias quake_ok  is << signal .tb_spinnennetz.DUT.quake_ok  : std_logic >>;
        alias draw_max  is << signal .tb_spinnennetz.DUT.draw_max  : integer range 0 to 1048575 >>;
        alias draw_last is << signal .tb_spinnennetz.DUT.draw_last : integer range 0 to 1048575 >>;
    begin
        wait for 1 us;
        rstc <= '1';
        wait until l4 = '0';
        wait for 50 us;
        assert over = '1' and msg_big = 12 report "kein Titelbild nach dem Reset" severity error;
        send(x"39"); wait for 100 us; send(x"B9");
        wait for 1 us;
        assert over = '0' and msg_big = 11 report "Leertaste startet kein Spiel" severity error;
        assert pl = 0 report "Spinne nicht in Bahn 0" severity error;
        wait until ready_tmr = 0 for 20 ms;
        report "Titelbild ok, Spiel gestartet, GET READY vorbei bei " & time'image(now);

        -- Cursor rechts, dann links: der erste Schritt kommt sofort
        -- (mit SIM_FAST_TICK wiederholt die gehaltene Taste schnell, daher nur der erste Wechsel)
        p0 := pl;
        send(x"4D"); wait on pl for 200 us; wait for 1 us;
        assert pl = (p0 + 1) mod 16 report "Cursor rechts: Bahn " & integer'image(pl) & " statt " & integer'image((p0 + 1) mod 16) severity error;
        send(x"CD"); wait for 60 us;
        p0 := pl;
        send(x"4B"); wait on pl for 200 us; wait for 1 us;
        assert pl = (p0 + 15) mod 16 report "Cursor links: Bahn " & integer'image(pl) & " statt " & integer'image((p0 + 15) mod 16) severity error;
        send(x"CB"); wait for 60 us;
        report "Tastatur ok";

        -- Maus: dx = +48 = zwei Bahnen im Uhrzeigersinn
        p0 := pl;
        send(x"F8"); send(x"30"); send(x"00");
        wait for 100 us;
        assert pl = (p0 + 2) mod 16 report "Maus: Bahn " & integer'image(pl) & " statt " & integer'image((p0 + 2) mod 16) severity error;
        report "Maus ok: Bahn " & integer'image(p0) & " -> " & integer'image(pl);
        p0 := pl;

        -- Driving Controller an Joystick 1: 00 -> 01 -> 11 -> 10 -> 00 = drei Rasten links
        send(x"FF"); send(x"01");
        send(x"FF"); send(x"03");
        send(x"FF"); send(x"02");
        send(x"FF"); send(x"00");
        wait for 100 us;
        assert l3 = '1' report "Driving Controller nicht erkannt" severity error;
        assert pl = (p0 + 13) mod 16 report "Driving Controller: Bahn " & integer'image(pl) & " statt " & integer'image((p0 + 13) mod 16) severity error;
        report "Driving Controller ok: Bahn " & integer'image(p0) & " -> " & integer'image(pl);
        assert over = '0' report "Spiel unerwartet vorbei" severity error;

        -- Leertaste halten: Dauerfeuer trifft Gegner
        sc0 := score;
        send(x"39");
        wait until ev_hit for 400 ms;
        assert ev_hit and score > sc0 report "kein Gegner getroffen" severity error;
        report "Treffer ok: Punkte " & integer'image(score) & " bei " & time'image(now);

        -- Panzer: ein Gegner am Rand in der Bahn der Spinne uebersteht das Dauerfeuer,
        -- das Netzbeben erledigt ihn. Ab hier ein Spieltakt je Bild, damit die
        -- Tasten schneller ankommen als der Biss.
        if arm_idx < 0 then wait until arm_idx >= 0 for 600 ms; end if;
        assert arm_idx >= 0 report "kein gepanzerter Gegner bei der Spinne" severity error;
        aj := arm_idx;
        hold <= '1';
        c0 := n_clang;
        wait for 100 ms;   -- 6 Bilder Dauerfeuer
        assert e_on(aj) = '1' report "gepanzerter Gegner von einem Schuss zerstoert" severity error;
        assert n_clang > c0 report "kein Abpraller am Panzer" severity error;
        report "Panzer ok: Gegner " & integer'image(aj) & " uebersteht das Dauerfeuer";
        sc0 := score;
        send(x"30");
        wait for 40 ms;
        assert quake_ok = '0' report "Netzbeben nicht ausgeloest" severity error;
        assert e_on(aj) = '0' report "Netzbeben erledigt den gepanzerten Gegner nicht" severity error;
        assert score > sc0 report "Netzbeben bringt keine Punkte" severity error;
        report "Netzbeben ok: Gegner jetzt " & integer'image(popcount(e_on)) & ", Punkte " & integer'image(score);
        send(x"B0"); send(x"B9");
        hold <= '0';

        -- ohne Abwehr: erst ein Leben weg, dann GAME OVER
        l0 := lives;
        wait until lives < l0 or over = '1' for 400 ms;
        assert lives < l0 or over = '1' report "kein Leben verloren" severity error;
        report "Leben verloren bei " & time'image(now) & ", noch " & integer'image(lives);
        if over = '0' then wait until over = '1' for 400 ms; end if;
        wait for 1 us;
        assert over = '1' and msg_big = 1 report "kein GAME OVER" severity error;
        report "GAME OVER bei " & time'image(now) & ", Punkte " & integer'image(score);
        send(x"39"); wait for 100 us; send(x"B9");
        assert over = '1' report "Feuer direkt nach GAME OVER startet ein Spiel" severity error;
        wait until over = '0' for 200 ms;
        wait for 1 us;
        assert over = '0' and msg_big /= 1 report "keine Vorfuehrung nach GAME OVER" severity error;
        report "Vorfuehrung ab " & time'image(now);
        wait for 5 ms;
        send(x"39"); wait for 100 us; send(x"B9");
        wait for 1 ms;
        assert over = '0' and lives = 2 and score = 0 report "Feuer in der Vorfuehrung startet kein Spiel" severity error;
        report "Feuer in der Vorfuehrung startet ein Spiel";

        if not auto_ok then wait until auto_ok for 2 sec; end if;
        assert auto_ok report "Vorfuehrung (AUTO) endet nicht oder macht keine Punkte" severity error;
        report "Zeichnen: laengstes Bild " & integer'image(draw_max) & " Takte, zuletzt " & integer'image(draw_last) &
               " (ein Bild hat 420000 Takte)";
        assert draw_max < 400000 report "Zeichnen zu langsam" severity error;
        done <= true;
        std.env.stop;
        wait;
    end process;

    P_AUTO: process
        alias over     is << signal .tb_spinnennetz.AUTO.over     : std_logic >>;
        alias score    is << signal .tb_spinnennetz.AUTO.score    : integer range 0 to 999999 >>;
        alias wave     is << signal .tb_spinnennetz.AUTO.wave     : integer range 1 to 99 >>;
        alias draw_max is << signal .tb_spinnennetz.AUTO.draw_max : integer range 0 to 1048575 >>;
        variable best, bw : integer := 0;
    begin
        wait until over = '0' for 100 ms;
        assert over = '0' report "AUTO: keine Vorfuehrung" severity error;
        report "AUTO: Vorfuehrung ab " & time'image(now);
        while over = '0' loop
            wait on over, score, wave for 3 sec;
            if score > best then best := score; end if;
            if wave > bw then bw := wave; end if;
            exit when now > 3 sec;
        end loop;
        report "AUTO: Vorfuehrung zu Ende bei " & time'image(now) & ", Punkte " & integer'image(best) &
               ", Welle " & integer'image(bw) & ", laengstes Bild " & integer'image(draw_max) & " Takte";
        auto_ok <= over = '1' and best > 0;
        wait;
    end process;
end architecture;
