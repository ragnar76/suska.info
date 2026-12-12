-- Testbench fuer Grenzflug (GHDL, VHDL-2008).
-- Zwei Instanzen mit SIM_FAST_TICK (Spieltakt pro Zeile):
--   DUT : wird nur ueber den AVR-Eingang gesteuert. Prueft Titelbild,
--         Start mit Leertaste, Schiff hoch und wenden, Strahl, Bombe
--         zerstoert Gegner (Punkte), Verlust eines Lebens, GAME OVER,
--         danach die Vorfuehrung und Feuer in der Vorfuehrung.
--   AUTO: IDLE_SEC = 1, geht von selbst in die Vorfuehrung. Prueft, dass
--         der Autopilot Gegner mit dem Strahl abschiesst (Punkte > 0).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_grenzflug is
end entity;

architecture sim of tb_grenzflug is
    signal clk16 : std_logic := '0';
    signal rstc  : std_logic := '0';
    signal cfg   : std_logic_vector(1 to 10) := (others => '1');
    signal rxd   : std_logic := '1';
    signal rx_m, rx_k : std_logic := '1'; -- zwei Sender, UND-verknuepft
    signal txd, txd2 : std_logic;
    signal l4, l4b : std_logic;
    signal done  : boolean := false;
    signal auto_ok : boolean := false;
    signal keepalive : boolean := false;
    constant BIT_T : time := 128 us;
begin
    clk16 <= not clk16 after 31250 ps when not done;
    rxd <= rx_m and rx_k;

    DUT: entity work.GRENZFLUG_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 10)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => open, V_G => open, V_B => open, V_HSYNC => open, V_VSYNC => open, VDAC_CLK => open,
                 KEYB_RxD => rxd, KEYB_TxD => txd,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4);

    AUTO: entity work.GRENZFLUG_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 1)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => open, V_G => open, V_B => open, V_HSYNC => open, V_VSYNC => open, VDAC_CLK => open,
                 KEYB_RxD => '1', KEYB_TxD => txd2,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4b);

    P_MAIN: process
        procedure send(b : std_logic_vector(7 downto 0)) is
        begin
            rx_m <= '0'; wait for BIT_T;
            for i in 0 to 7 loop rx_m <= b(i); wait for BIT_T; end loop;
            rx_m <= '1'; wait for BIT_T;
            wait for 1 ns;
        end procedure;
        variable y0 : integer;
        alias over    is << signal .tb_grenzflug.DUT.over     : std_logic >>;
        alias msg_big is << signal .tb_grenzflug.DUT.msg_big  : integer range 0 to 15 >>;
        alias ship_y  is << signal .tb_grenzflug.DUT.ship_y   : integer range 0 to 511 >>;
        alias ship_dir is << signal .tb_grenzflug.DUT.ship_dir : std_logic >>;
        alias b_on    is << signal .tb_grenzflug.DUT.b_on     : std_logic_vector(0 to 2) >>;
        alias e_vis   is << signal .tb_grenzflug.DUT.e_vis    : std_logic_vector(0 to 7) >>;
        alias score   is << signal .tb_grenzflug.DUT.score    : integer range 0 to 999999 >>;
        alias lives   is << signal .tb_grenzflug.DUT.lives    : integer range 0 to 9 >>;
        alias bombs   is << signal .tb_grenzflug.DUT.bombs    : integer range 0 to 9 >>;
        alias wave    is << signal .tb_grenzflug.DUT.wave     : integer range 1 to 99 >>;
    begin
        wait for 1 us;
        rstc <= '1';
        wait until l4 = '0';
        wait for 50 us;
        assert over = '1' and msg_big = 8 report "kein Titelbild nach dem Reset" severity error;
        send(x"39"); wait for 100 us; send(x"B9");
        assert over = '0' report "Leertaste startet kein Spiel" severity error;
        report "Titelbild ok, Spiel gestartet";

        -- Cursor hoch
        y0 := ship_y;
        send(x"48"); wait for 300 us; send(x"C8");
        assert ship_y < y0 report "Cursor hoch bewegt das Schiff nicht" severity error;
        -- Cursor links wendet das Schiff
        send(x"4B"); wait for 100 us; send(x"CB");
        assert ship_dir = '0' report "Cursor links wendet das Schiff nicht" severity error;
        report "Steuerung ok: Schiff y " & integer'image(y0) & " -> " & integer'image(ship_y);

        -- Strahl
        send(x"39");
        wait for 50 us;
        assert b_on /= "000" report "kein Strahl" severity error;
        send(x"B9");
        report "Strahl ok";

        -- Bombe, sobald ein Gegner im Bild ist
        wait until e_vis /= "00000000" for 300 ms;
        assert e_vis /= "00000000" report "kein Gegner im Bild" severity error;
        send(x"30"); wait for 100 us; send(x"B0");
        wait until score > 0 for 5 ms;
        assert score > 0 and bombs = 2 report "Bombe zerstoert keinen Gegner" severity error;
        report "Bombe ok: " & integer'image(score) & " Punkte bei " & time'image(now);

        -- ohne Abwehr geht ein Leben verloren, dann das Spiel
        keepalive <= true;
        wait until lives < 3 for 2 sec;
        assert lives < 3 report "kein Leben verloren" severity error;
        report "Leben verloren bei " & time'image(now) & ", Welle " & integer'image(wave);
        wait until over = '1' for 3 sec;
        keepalive <= false;
        wait for 1 us;
        assert over = '1' and msg_big = 1 report "kein GAME OVER" severity error;
        report "GAME OVER bei " & time'image(now) & " mit " & integer'image(score) & " Punkten";

        -- ohne Eingabe nach IDLE_SEC in die Vorfuehrung
        wait until over = '0' for 300 ms;
        wait for 1 us;
        assert over = '0' and msg_big /= 1 report "keine Vorfuehrung nach GAME OVER" severity error;
        report "Vorfuehrung ab " & time'image(now);
        wait for 5 ms;
        send(x"39"); wait for 100 us; send(x"B9");
        assert over = '0' and lives = 3 and score = 0 report "Feuer in der Vorfuehrung startet kein Spiel" severity error;
        report "Feuer in der Vorfuehrung startet ein Spiel";

        if not auto_ok then wait until auto_ok for 3 sec; end if;
        assert auto_ok report "Autopilot trifft nichts" severity error;
        done <= true;
        std.env.stop;
        wait;
    end process;

    -- haelt die Eingabe am Leben (kurz Cursor runter), damit das Spiel
    -- nicht in die Vorfuehrung wechselt, waehrend auf GAME OVER gewartet wird
    P_KEEP: process
        procedure send(b : std_logic_vector(7 downto 0)) is
        begin
            rx_k <= '0'; wait for BIT_T;
            for i in 0 to 7 loop rx_k <= b(i); wait for BIT_T; end loop;
            rx_k <= '1'; wait for BIT_T;
            wait for 1 ns;
        end procedure;
    begin
        wait until keepalive;
        while keepalive loop
            send(x"50"); send(x"D0");
            wait for 30 ms;
        end loop;
        wait until not keepalive;
    end process;

    P_AUTO: process
        alias over  is << signal .tb_grenzflug.AUTO.over  : std_logic >>;
        alias score is << signal .tb_grenzflug.AUTO.score : integer range 0 to 999999 >>;
        alias wave  is << signal .tb_grenzflug.AUTO.wave  : integer range 1 to 99 >>;
    begin
        wait until over = '0' for 100 ms;
        assert over = '0' report "AUTO: keine Vorfuehrung nach IDLE_SEC" severity error;
        report "AUTO: Vorfuehrung ab " & time'image(now);
        wait until score > 0 for 2 sec;
        report "AUTO: Autopilot " & integer'image(score) & " Punkte, Welle " & integer'image(wave) & " bei " & time'image(now);
        auto_ok <= score > 0;
        wait;
    end process;
end architecture;
