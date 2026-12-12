-- Testbench fuer Ziegelei (GHDL, VHDL-2008).
-- Zwei Instanzen mit SIM_FAST_TICK (Spieltakt pro Zeile):
--   DUT : normale Steuerung, IDLE_SEC = 6. Prueft Titelbild, Demo nach
--         Leerlauf, Feuer in der Demo startet ein Spiel, IKBD-Kommandos,
--         Tasten, Joystick, Driving Controller, Abschuss, GAME OVER nach
--         drei Baellen, Demo nach Leerlauf und Rueckkehr zum Titelbild durch
--         eine Eingabe in der Demo.
--   AUTO: AUTOPLAY, der Schlaeger folgt dem Ball. Prueft, dass eine ganze
--         Mauer abgeraeumt wird: 12 x (6+5+4+3+2+1) = 252 Punkte, Mauer 2.
-- Bereichsverletzungen bricht GHDL von selbst als Fehler ab.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ziegelei is
end entity;

architecture sim of tb_ziegelei is
    signal clk16 : std_logic := '0';
    signal rstc  : std_logic := '0';
    signal cfg   : std_logic_vector(1 to 10) := (others => '1');
    signal rxd   : std_logic := '1';
    signal txd, txd2 : std_logic;
    signal l4, l4b : std_logic;
    signal done  : boolean := false;
    signal dsclk, dsync : std_logic;
    signal dac_words : integer := 0;
    signal auto_ok : boolean := false;
    constant BIT_T : time := 128 us;
begin
    clk16 <= not clk16 after 31250 ps when not done;

    DUT: entity work.ZIEGELEI_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 6)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => open, V_G => open, V_B => open, V_HSYNC => open, V_VSYNC => open, VDAC_CLK => open,
                 KEYB_RxD => rxd, KEYB_TxD => txd,
                 DAC_SCLK => dsclk, DAC_SDATA => open, DAC_SYNCn => dsync, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4);

    AUTO: entity work.ZIEGELEI_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, AUTOPLAY => true)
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
        type gseq_t is array (0 to 3) of std_logic_vector(7 downto 0);
        constant GSEQ : gseq_t := (x"00", x"01", x"03", x"02");
        variable p0 : integer;
        alias px    is << signal .tb_ziegelei.DUT.px    : integer range 8 to 568 >>;
        alias game_lives is << signal .tb_ziegelei.DUT.lives : integer range 0 to 3 >>;
        alias by    is << signal .tb_ziegelei.DUT.by    : integer range 0 to 511 >>;
        alias mode  is << signal .tb_ziegelei.DUT.mode  : integer range 0 to 3 >>;
        alias game_level is << signal .tb_ziegelei.DUT.level : integer range 1 to 9 >>;
    begin
        wait for 1 us;
        rstc <= '1';
        wait until l4 = '0';
        wait for 50 us;
        assert mode = 0 report "nach dem Reset kein Titelbild" severity error;

        -- Leerlauf: Demo (6 s = 360 Bilder, hier 360 Zeilen)
        wait until mode = 2 for 30 ms;
        assert mode = 2 report "keine Demo nach Leerlauf" severity error;
        wait until by < 400 for 10 ms;
        assert by < 400 report "Demo schiesst den Ball nicht ab" severity error;
        report "Demo laeuft bei " & time'image(now);

        -- Feuer in der Demo: Spiel startet, Ball liegt auf dem Schlaeger
        send(x"39"); send(x"B9");
        assert mode = 1 report "Feuer in der Demo startet kein Spiel" severity error;
        report "Spiel gestartet bei " & time'image(now);

        -- Cursor links halten
        p0 := px;
        send(x"4B");
        wait for 300 us;
        assert px < p0 report "Cursor links bewegt den Schlaeger nicht" severity error;
        send(x"CB");
        report "Tastatur ok: Schlaeger von " & integer'image(p0) & " auf " & integer'image(px);

        -- Joystick 1 rechts
        p0 := px;
        send(x"FF"); send(x"08");
        wait for 300 us;
        assert px > p0 report "Joystick rechts wirkt nicht" severity error;
        send(x"FF"); send(x"00");
        report "Joystick ok: Schlaeger von " & integer'image(p0) & " auf " & integer'image(px);

        -- Driving Controller an Joystick 0: erkennen, dann 4 Schritte vorwaerts = 4 x 16 Pixel nach links
        -- (der Schlaeger steht nach dem Joystick-Test am rechten Rand)
        send(x"FE"); send(GSEQ(1)); send(x"FE"); send(GSEQ(2));
        wait for 100 us;
        p0 := px;
        for i in 3 to 6 loop send(x"FE"); send(GSEQ(i mod 4)); end loop;
        wait for 100 us;
        assert px = p0 - 64 report "Driving Controller: " & integer'image(px - p0) & " statt -64 Pixel" severity error;
        report "Driving Controller ok: 4 Schritte = " & integer'image(px - p0) & " Pixel";

        -- Abschuss mit der Leertaste, danach drei Baelle verlieren (Schlaeger bewegt sich nicht)
        send(x"39"); send(x"B9");
        wait for 100 us;
        assert by < 440 report "Ball nicht abgeschossen" severity error;
        for n in 1 to 3 loop
            wait until game_lives = 3 - n for 2 sec;
            if game_lives > 0 then send(x"39"); send(x"B9"); end if;
        end loop;
        assert game_lives = 0 and mode = 3 report "Spielende nach drei Baellen nicht erreicht" severity error;
        report "Drei Baelle verloren, GAME OVER bei " & time'image(now);

        -- Feuer sofort danach wirkt nicht (3 s Sperre)
        send(x"39"); send(x"B9");
        assert mode = 3 report "Feuer waehrend der Sperre startet ein Spiel" severity error;
        -- Leerlauf nach GAME OVER: Demo; dann eine Richtung: Titelbild
        wait until mode = 2 for 50 ms;
        assert mode = 2 report "keine Demo nach GAME OVER" severity error;
        send(x"4B"); send(x"CB");
        assert mode = 0 and game_lives = 3 report "Eingabe in der Demo fuehrt nicht zum Titelbild" severity error;
        report "Demo nach GAME OVER, zurueck zum Titelbild bei " & time'image(now);

        wait until auto_ok for 3 sec;
        assert auto_ok report "AUTOPLAY hat die Mauer nicht abgeraeumt" severity error;
        assert dac_words > 100 report "keine DAC-Woerter" severity error;
        done <= true;
        std.env.stop;
        wait;
    end process;

    P_AUTO: process
        alias level is << signal .tb_ziegelei.AUTO.level : integer range 1 to 9 >>;
        alias score is << signal .tb_ziegelei.AUTO.score : work.ziegel_pkg.bcd4_t >>;
        alias lives is << signal .tb_ziegelei.AUTO.lives : integer range 0 to 3 >>;
        variable s : integer;
    begin
        wait until level = 2 for 3 sec;
        s := score(3) * 1000 + score(2) * 100 + score(1) * 10 + score(0);
        report "AUTOPLAY: Mauer " & integer'image(level) & ", " & integer'image(s) &
               " Punkte, Baelle uebrig " & integer'image(lives) & ", bei " & time'image(now);
        assert level = 2 and s = 252 report "Mauer 1 nicht korrekt abgeraeumt" severity error;
        auto_ok <= level = 2 and s = 252;
        wait;
    end process;

    P_DAC: process
    begin
        wait until falling_edge(dsync);
        dac_words <= dac_words + 1;
    end process;
end architecture;
