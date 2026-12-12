-- Testbench fuer Lindwurm (GHDL, VHDL-2008).
-- Zwei Instanzen mit SIM_FAST_TICK (Spieltakt pro Zeile):
--   DUT : nur ueber den AVR-Eingang gesteuert, START_LIVES = 2. Prueft
--         Titelbild, Start mit der Leertaste, Cursortasten, Maus, dass
--         Schuesse Kristalle anschlagen und Glieder treffen (Punkte, der
--         Wurm zerfaellt), ein verlorenes Leben, GAME OVER, danach die
--         Vorfuehrung und Feuer in der Vorfuehrung.
--   AUTO: IDLE_SEC = 1, geht von selbst in die Vorfuehrung. Prueft, dass
--         der Computer Punkte macht und die Vorfuehrung irgendwann endet.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_lindwurm is
end entity;

architecture sim of tb_lindwurm is
    signal clk16 : std_logic := '0';
    signal rstc  : std_logic := '0';
    signal cfg   : std_logic_vector(1 to 10) := (others => '1');
    signal rxd   : std_logic := '1';
    signal txd, txd2 : std_logic;
    signal l4, l4b : std_logic;
    signal done  : boolean := false;
    signal auto_ok : boolean := false;
    signal ev_cry, ev_seg, ev_split : boolean := false;
    constant BIT_T : time := 128 us;

    function popcount(v : std_logic_vector) return integer is
        variable n : integer := 0;
    begin
        for i in v'range loop if v(i) = '1' then n := n + 1; end if; end loop;
        return n;
    end function;
begin
    clk16 <= not clk16 after 31250 ps when not done;

    DUT: entity work.LINDWURM_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 15, START_LIVES => 2)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => open, V_G => open, V_B => open, V_HSYNC => open, V_VSYNC => open, VDAC_CLK => open,
                 KEYB_RxD => rxd, KEYB_TxD => txd,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4);

    AUTO: entity work.LINDWURM_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 1)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => open, V_G => open, V_B => open, V_HSYNC => open, V_VSYNC => open, VDAC_CLK => open,
                 KEYB_RxD => '1', KEYB_TxD => txd2,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4b);

    -- Ereignisse im DUT mitschreiben (Toene 1 = Kristall, 2/3 = Glied/Kopf)
    P_EV: process
        alias clk       is << signal .tb_lindwurm.DUT.clk       : std_logic >>;
        alias snd_start is << signal .tb_lindwurm.DUT.snd_start : std_logic >>;
        alias snd_id    is << signal .tb_lindwurm.DUT.snd_id    : integer range 0 to 15 >>;
        alias s_on      is << signal .tb_lindwurm.DUT.s_on      : std_logic_vector(0 to 15) >>;
        alias s_head    is << signal .tb_lindwurm.DUT.s_head    : std_logic_vector(0 to 15) >>;
    begin
        wait until rising_edge(clk);
        if snd_start = '1' and snd_id = 1 then ev_cry <= true; end if;
        if snd_start = '1' and (snd_id = 2 or snd_id = 3) then ev_seg <= true; end if;
        if popcount(s_on and s_head) >= 2 then ev_split <= true; end if;
    end process;

    P_MAIN: process
        procedure send(b : std_logic_vector(7 downto 0)) is
        begin
            rxd <= '0'; wait for BIT_T;
            for i in 0 to 7 loop rxd <= b(i); wait for BIT_T; end loop;
            rxd <= '1'; wait for BIT_T;
        end procedure;
        variable x0, y0, sc0 : integer;
        alias px      is << signal .tb_lindwurm.DUT.px      : integer range 0 to 624 >>;
        alias py      is << signal .tb_lindwurm.DUT.py      : integer range 384 to 464 >>;
        alias over    is << signal .tb_lindwurm.DUT.over    : std_logic >>;
        alias msg_big is << signal .tb_lindwurm.DUT.msg_big : integer range 0 to 15 >>;
        alias score   is << signal .tb_lindwurm.DUT.score   : integer range 0 to 999999 >>;
        alias lives   is << signal .tb_lindwurm.DUT.lives   : integer range 0 to 7 >>;
        alias s_on    is << signal .tb_lindwurm.DUT.s_on    : std_logic_vector(0 to 15) >>;
    begin
        wait for 1 us;
        rstc <= '1';
        wait until l4 = '0';
        wait for 50 us;
        assert over = '1' and msg_big = 9 report "kein Titelbild nach dem Reset" severity error;
        send(x"39"); wait for 100 us; send(x"B9");
        assert over = '0' report "Leertaste startet kein Spiel" severity error;
        wait until s_on /= x"0000" for 20 ms;
        assert popcount(s_on) = 10 report "Wurm nicht mit 10 Gliedern gestartet" severity error;
        report "Titelbild ok, Spiel gestartet, Wurm mit " & integer'image(popcount(s_on)) & " Gliedern";

        -- Cursor links halten
        x0 := px;
        send(x"4B"); wait for 300 us; send(x"CB");
        assert px < x0 report "Cursor links bewegt die Kanone nicht" severity error;
        report "Tastatur ok: x von " & integer'image(x0) & " auf " & integer'image(px);

        -- Maus: dx = +40, dy = -20 (nach oben)
        x0 := px; y0 := py;
        send(x"F8"); send(x"28"); send(x"EC");
        wait for 100 us;
        assert px = x0 + 40 and py = y0 - 20
            report "Maus: " & integer'image(px - x0) & "/" & integer'image(py - y0) & " statt 40/-20" severity error;
        report "Maus ok: " & integer'image(px - x0) & "/" & integer'image(py - y0);

        -- Leertaste halten: Dauerfeuer schlaegt Kristalle an und trifft den Wurm
        sc0 := score;
        send(x"39");
        wait until ev_cry and ev_seg and ev_split for 400 ms;
        assert ev_cry report "kein Kristall angeschlagen" severity error;
        assert ev_seg and score > sc0 report "kein Glied getroffen" severity error;
        assert ev_split report "Wurm zerfaellt nicht" severity error;
        report "Treffer ok: Punkte " & integer'image(score) & ", Glieder " & integer'image(popcount(s_on)) & " bei " & time'image(now);
        send(x"B9");

        -- ohne Abwehr: erst ein Leben weg, dann GAME OVER
        wait until lives = 1 for 1500 ms;
        assert lives = 1 report "kein Leben verloren" severity error;
        report "Leben verloren bei " & time'image(now);
        wait until over = '1' for 1500 ms;
        wait for 1 us;
        assert over = '1' and msg_big = 1 report "kein GAME OVER" severity error;
        report "GAME OVER bei " & time'image(now) & ", Punkte " & integer'image(score);
        send(x"39"); wait for 100 us; send(x"B9");
        assert over = '1' report "Feuer direkt nach GAME OVER startet ein Spiel" severity error;
        wait until over = '0' for 100 ms;
        wait for 1 us;
        assert over = '0' and msg_big /= 1 report "keine Vorfuehrung nach GAME OVER" severity error;
        report "Vorfuehrung ab " & time'image(now);
        wait for 5 ms;
        send(x"39"); wait for 100 us; send(x"B9");
        wait for 1 ms;
        assert over = '0' and lives = 2 and (score = 0 or score < 50) report "Feuer in der Vorfuehrung startet kein Spiel" severity error;
        report "Feuer in der Vorfuehrung startet ein Spiel";

        if not auto_ok then wait until auto_ok for 2 sec; end if;
        assert auto_ok report "Vorfuehrung (AUTO) endet nicht oder macht keine Punkte" severity error;
        done <= true;
        std.env.stop;
        wait;
    end process;

    P_AUTO: process
        alias over  is << signal .tb_lindwurm.AUTO.over  : std_logic >>;
        alias score is << signal .tb_lindwurm.AUTO.score : integer range 0 to 999999 >>;
        alias wave  is << signal .tb_lindwurm.AUTO.wave  : integer range 1 to 99 >>;
        variable best : integer := 0;
    begin
        wait until over = '0' for 100 ms;
        assert over = '0' report "AUTO: keine Vorfuehrung" severity error;
        report "AUTO: Vorfuehrung ab " & time'image(now);
        while over = '0' loop
            wait on over, score for 3 sec;
            if score > best then best := score; end if;
            exit when now > 3 sec;
        end loop;
        report "AUTO: Vorfuehrung zu Ende bei " & time'image(now) & ", Punkte " & integer'image(best) & ", Welle " & integer'image(wave);
        auto_ok <= over = '1' and best > 0;
        wait;
    end process;
end architecture;
