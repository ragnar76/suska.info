-- Testbench fuer Himmelswacht (GHDL, VHDL-2008).
-- Zwei Instanzen mit SIM_FAST_TICK (Spieltakt pro Zeile):
--   DUT : wird nur ueber den AVR-Eingang gesteuert. Prueft Titelbild,
--         Start mit Leertaste, Cursortasten, Maus, Abschuss einer
--         Abfangrakete mit Explosion, dass das Spiel ohne Abwehr endet
--         (GAME OVER), danach die Vorfuehrung und Feuer in der Vorfuehrung.
--   AUTO: IDLE_SEC = 1, geht von selbst in die Vorfuehrung. Prueft, dass
--         der Computer Raketen abfaengt und mindestens Welle 3 erreicht.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_himmelswacht is
end entity;

architecture sim of tb_himmelswacht is
    signal clk16 : std_logic := '0';
    signal rstc  : std_logic := '0';
    signal cfg   : std_logic_vector(1 to 10) := (others => '1');
    signal rxd   : std_logic := '1';
    signal txd, txd2 : std_logic;
    signal l4, l4b : std_logic;
    signal done  : boolean := false;
    signal auto_ok : boolean := false;
    constant BIT_T : time := 128 us;
begin
    clk16 <= not clk16 after 31250 ps when not done;

    DUT: entity work.HIMMELSWACHT_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 60)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => open, V_G => open, V_B => open, V_HSYNC => open, V_VSYNC => open, VDAC_CLK => open,
                 KEYB_RxD => rxd, KEYB_TxD => txd,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4);

    AUTO: entity work.HIMMELSWACHT_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 1)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => open, V_G => open, V_B => open, V_HSYNC => open, V_VSYNC => open, VDAC_CLK => open,
                 KEYB_RxD => '1', KEYB_TxD => txd2,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4b);

    P_MAIN: process
        procedure send(b : std_logic_vector(7 downto 0)) is
        begin
            rxd <= '0'; wait for BIT_T;
            for i in 0 to 7 loop rxd <= b(i); wait for BIT_T; end loop;
            rxd <= '1'; wait for BIT_T;
        end procedure;
        variable x0, y0 : integer;
        alias chx  is << signal .tb_himmelswacht.DUT.chx  : integer range 0 to 639 >>;
        alias chy  is << signal .tb_himmelswacht.DUT.chy  : integer range 0 to 479 >>;
        alias i_on is << signal .tb_himmelswacht.DUT.i_on : std_logic_vector(0 to 3) >>;
        alias x_on is << signal .tb_himmelswacht.DUT.x_on : std_logic_vector(0 to 7) >>;
        alias over is << signal .tb_himmelswacht.DUT.over : std_logic >>;
        alias city is << signal .tb_himmelswacht.DUT.city : std_logic_vector(0 to 5) >>;
        alias wave is << signal .tb_himmelswacht.DUT.wave : integer range 1 to 99 >>;
        alias msg_big is << signal .tb_himmelswacht.DUT.msg_big : integer range 0 to 15 >>;
        alias score is << signal .tb_himmelswacht.DUT.score : integer range 0 to 999999 >>;
    begin
        wait for 1 us;
        rstc <= '1';
        wait until l4 = '0';
        wait for 50 us;
        assert over = '1' and msg_big = 7 report "kein Titelbild nach dem Reset" severity error;
        send(x"39"); wait for 100 us; send(x"B9");
        assert over = '0' report "Leertaste startet kein Spiel" severity error;
        report "Titelbild ok, Spiel gestartet";

        -- Cursor links halten
        x0 := chx;
        send(x"4B"); wait for 300 us; send(x"CB");
        assert chx < x0 report "Cursor links bewegt das Fadenkreuz nicht" severity error;
        report "Tastatur ok: Fadenkreuz x von " & integer'image(x0) & " auf " & integer'image(chx);

        -- Maus: F8 (keine Taste), dx = +40, dy = -30 (nach oben)
        x0 := chx; y0 := chy;
        send(x"F8"); send(x"28"); send(x"E2");
        wait for 100 us;
        assert chx = x0 + 40 and chy = y0 - 30
            report "Maus: Fadenkreuz " & integer'image(chx - x0) & "/" & integer'image(chy - y0) & " statt 40/-30" severity error;
        report "Maus ok: Fadenkreuz um " & integer'image(chx - x0) & "/" & integer'image(chy - y0);

        -- Feuer mit der linken Maustaste (FA = linke Taste), loslassen mit F8
        -- (die Rakete startet schon mit dem Kopfbyte; mit SIM_FAST_TICK ist sie
        -- am Ziel, bevor dx und dy uebertragen sind)
        send(x"FA");
        wait for 50 us;
        assert i_on /= "0000" report "keine Abfangrakete gestartet" severity error;
        send(x"00"); send(x"00");
        send(x"F8"); send(x"00"); send(x"00");
        wait until x_on /= "00000000" for 50 ms;
        assert x_on /= "00000000" report "Abfangrakete explodiert nicht" severity error;
        report "Abschuss ok: Explosion bei " & time'image(now);

        -- Ohne Abwehr muessen irgendwann alle Staedte fallen
        wait until over = '1' for 3 sec;
        assert over = '1' and city = "000000" report "Spiel endet nicht" severity error;
        report "Spiel vorbei ohne Abwehr in Welle " & integer'image(wave) & " bei " & time'image(now);
        wait for 1 ms;
        assert msg_big = 1 report "kein GAME OVER" severity error;
        -- in den ersten 3 s startet Feuer nichts
        send(x"39"); wait for 100 us; send(x"B9");
        assert over = '1' report "Feuer direkt nach GAME OVER startet ein Spiel" severity error;
        -- ohne Eingabe nach IDLE_SEC in die Vorfuehrung
        wait until over = '0' for 500 ms; -- mit Zeit fuer die Namenseingabe
        wait for 1 us;
        assert over = '0' and msg_big = 0 report "keine Vorfuehrung nach GAME OVER" severity error;
        report "GAME OVER ok, Vorfuehrung ab " & time'image(now);
        wait for 5 ms;
        send(x"39"); wait for 100 us; send(x"B9");
        assert over = '0' and score = 0 and city = "111111" report "Feuer in der Vorfuehrung startet kein neues Spiel" severity error;
        report "Feuer in der Vorfuehrung startet ein Spiel";

        if not auto_ok then wait until auto_ok for 3 sec; end if;
        assert auto_ok report "AUTOPLAY erreicht Welle 3 nicht" severity error;
        done <= true;
        std.env.stop;
        wait;
    end process;

    P_AUTO: process
        alias wave  is << signal .tb_himmelswacht.AUTO.wave  : integer range 1 to 99 >>;
        alias score is << signal .tb_himmelswacht.AUTO.score : integer range 0 to 999999 >>;
        alias city  is << signal .tb_himmelswacht.AUTO.city  : std_logic_vector(0 to 5) >>;
        alias over  is << signal .tb_himmelswacht.AUTO.over  : std_logic >>;
    begin
        wait until over = '0' for 100 ms;
        assert over = '0' report "AUTO: keine Vorfuehrung nach IDLE_SEC" severity error;
        report "AUTO: Vorfuehrung ab " & time'image(now);
        wait until wave = 3 or over = '1' for 4 sec;
        report "AUTOPLAY: Welle " & integer'image(wave) & ", " & integer'image(score) &
               " Punkte, Staedte " & to_string(city) & ", bei " & time'image(now);
        auto_ok <= wave >= 3;
        wait;
    end process;
end architecture;
