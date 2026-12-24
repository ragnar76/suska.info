-- Testbench fuer Pong (GHDL, VHDL-2008).
-- SIM_FAST_TICK: das Spiel rechnet einmal pro Zeile statt pro Bild,
-- damit ein ganzes Spiel in Millisekunden simulierter Zeit durchlaeuft.
-- Bereichsverletzungen (Ball ausserhalb des Felds, Geschwindigkeit zu
-- gross) bricht GHDL von selbst als Fehler ab.
-- Ablauf: Titelbild, Eingaben, Demo nach IDLE_SEC ohne Eingabe, Start
-- aus der Demo, ein ganzes Spiel bis GAME OVER (Start ist dort zuerst
-- gesperrt), danach wieder Demo und nach dem Demo-Spiel das Titelbild.
-- Der Modus wird an msg_big (5 Titel, 1 Game Over) und am Signal demo
-- abgelesen.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_pong is
end entity;

architecture sim of tb_pong is
    signal clk16 : std_logic := '0';
    signal rstc  : std_logic := '0';
    signal cfg   : std_logic_vector(1 to 10) := (others => '1');
    signal vr, vg, vb : std_logic_vector(9 downto 0);
    signal hs, vs, dclk : std_logic;
    signal rxd   : std_logic := '1';
    signal txd   : std_logic;
    signal l1, l2, l3, l4 : std_logic;
    signal done  : boolean := false;
    signal dsclk, dsdata, dsync, dldac : std_logic;
    signal tone_words, dac_words, ldac_pulses : integer := 0;
    signal dac_err : boolean := false;
    constant BIT_T : time := 128 us;

begin
    clk16 <= not clk16 after 31250 ps when not done;

    DUT: entity work.PONG_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SERVE_FRAMES => 2, IDLE_SEC => 5, SIM_FAST_TICK => true)
        port map(CLK_IN6 => clk16,
                 RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => vr, V_G => vg, V_B => vb, V_HSYNC => hs, V_VSYNC => vs, VDAC_CLK => dclk,
                 KEYB_RxD => rxd, KEYB_TxD => txd,
                 DAC_SCLK => dsclk, DAC_SDATA => dsdata, DAC_SYNCn => dsync, DAC_LDACn => dldac, LED1 => l1, LED2 => l2, LED3 => l3, LED4 => l4);

    P_MAIN: process
        procedure send(b : std_logic_vector(7 downto 0)) is
        begin
            rxd <= '0'; wait for BIT_T;
            for i in 0 to 7 loop rxd <= b(i); wait for BIT_T; end loop;
            rxd <= '1'; wait for BIT_T;
        end procedure;
        variable ry0, hits, last_vx : integer;
        type gseq_t is array (0 to 3) of std_logic_vector(7 downto 0);
        constant GSEQ : gseq_t := (x"00", x"01", x"03", x"02"); -- Gray-Folge auf hoch/runter
        alias k_w     is << signal .tb_pong.DUT.k_w     : std_logic >>;
        alias joy1    is << signal .tb_pong.DUT.joy1    : std_logic_vector(7 downto 0) >>;
        alias ry      is << signal .tb_pong.DUT.ry      : integer range 8 to 408 >>;
        alias drv_det is << signal .tb_pong.DUT.drv_det : std_logic_vector(0 to 1) >>;
        alias bx      is << signal .tb_pong.DUT.bx      : integer range -32 to 703 >>;
        alias score_l is << signal .tb_pong.DUT.score_l : integer range 0 to 9 >>;
        alias score_r is << signal .tb_pong.DUT.score_r : integer range 0 to 9 >>;
        alias vx      is << signal .tb_pong.DUT.vx      : integer range -9 to 9 >>;
        alias msg_big is << signal .tb_pong.DUT.msg_big : integer range 0 to 15 >>;
        alias msg_small is << signal .tb_pong.DUT.msg_small : integer range 0 to 15 >>;
        alias demo    is << signal .tb_pong.DUT.demo    : std_logic >>;
        impure function is_title return boolean is begin return msg_big = 5; end function;
        impure function is_over  return boolean is begin return msg_big = 1; end function;
        impure function is_demo  return boolean is begin return msg_big = 0 and demo = '1'; end function;
        impure function is_play  return boolean is begin return msg_big = 0 and demo = '0'; end function;
    begin
        wait for 1 us;
        rstc <= '1';
        wait until l4 = '0';
        wait for 50 us;
        assert is_title report "nach dem Reset kein Titelbild" severity error;
        report "Titelbild ok";
        ry0 := ry;

        -- Maus-Paket F8 05 FB muss komplett uebersprungen werden, dann W gedrueckt
        send(x"F8"); send(x"05"); send(x"FB");
        send(x"11");
        wait for 10 us;
        assert k_w = '1' report "W nicht erkannt (Mauspaket falsch uebersprungen?)" severity error;
        wait for 1 ms;
        assert ry < ry0 report "rechter Schlaeger bewegt sich nicht" severity error;
        report "Tastatur ok: W erkannt, Schlaeger von " & integer'image(ry0) & " auf " & integer'image(ry);

        -- Joystick 1: FF 01 = hoch
        send(x"FF"); send(x"01");
        wait for 10 us;
        assert joy1 = x"01" report "Joystick-Paket falsch" severity error;
        send(x"91"); -- W loslassen
        wait for 10 us;
        assert k_w = '0' report "W-Loslassen nicht erkannt" severity error;
        send(x"FF"); send(x"00");
        report "Joystick ok, Loslassen ok";

        -- Joystick 1 runter halten: rechter Schlaeger faehrt nach unten
        ry0 := ry;
        send(x"FF"); send(x"02");
        wait for 1 ms;
        assert ry > ry0 report "Joystick bewegt den rechten Schlaeger nicht" severity error;
        assert drv_det = "00" report "Joystick faelschlich als Driving Controller erkannt" severity error;
        send(x"FF"); send(x"00");
        wait for 100 us;

        -- Driving Controller an Joystick 0. Die ersten zwei Schritte (01, 11) dienen der Erkennung;
        -- 01 wirkt davor noch kurz als "hoch" (in der Simulation wegen SIM_FAST_TICK deutlich).
        send(x"FE"); send(GSEQ(1)); send(x"FE"); send(GSEQ(2));
        wait for 100 us;
        assert drv_det = "10" report "Driving Controller nicht erkannt" severity error;
        -- Schlaeger steht jetzt oben (kurzes "hoch" vor der Erkennung), also erst runter
        -- 4 Schritte vorwaerts: (11 -> 10 -> 00 -> 01 -> 11) 4 x 12 Pixel nach unten
        ry0 := ry;
        for i in 3 to 6 loop send(x"FE"); send(GSEQ(i mod 4)); end loop;
        wait for 100 us;
        assert ry = ry0 + 4 * 12 report "Driving Controller vorwaerts: " & integer'image(ry - ry0) severity error;
        -- 4 Schritte rueckwaerts (11 -> 01 -> 00 -> 10 -> 11): 4 x 12 Pixel nach oben
        ry0 := ry;
        for i in 1 downto -2 loop send(x"FE"); send(GSEQ(i mod 4)); end loop;
        wait for 100 us;
        assert ry = ry0 - 4 * 12 report "Driving Controller rueckwaerts: " & integer'image(ry - ry0) severity error;
        report "Driving Controller ok: je 4 Schritte, 48 Pixel runter und wieder hoch";
        -- Stand 11 (hoch+runter) zaehlt jetzt nicht mehr als Joystick: Schlaeger bleibt stehen
        ry0 := ry;
        wait for 1 ms;
        assert ry = ry0 report "Driving Controller wirkt in Ruhe wie ein Joystick" severity error;
        send(x"FE"); send(GSEQ(3)); send(x"FE"); send(GSEQ(0));

        -- ohne Eingabe: nach IDLE_SEC Demo
        wait on msg_big, demo until is_demo for 30 ms;
        assert is_demo report "keine Demo ohne Eingabe" severity error;
        report "Demo ok: beginnt bei " & time'image(now);
        wait for 5 ms;

        -- Start in der Demo: richtiges Spiel
        send(x"39");
        wait for 100 us;
        assert is_play report "Start in der Demo beginnt kein Spiel" severity error;
        send(x"B9");
        report "Start aus der Demo ok";

        -- Joystick 1 hoch halten (zaehlt als Eingabe, also keine Demo), bis das Spiel aus ist
        send(x"FF"); send(x"01");
        hits := 0; last_vx := vx;
        loop
            wait on vx, score_l, score_r, msg_big for 2 sec;
            if vx /= last_vx and vx /= 0 and last_vx /= 0 and (vx > 0) /= (last_vx > 0) then
                hits := hits + 1;
            end if;
            last_vx := vx;
            assert not is_demo report "Demo trotz Eingabe" severity error;
            exit when is_over or now > 3 sec;
        end loop;
        wait for 1 us;
        assert is_over and (score_l = 9 or score_r = 9) report "Spiel endet nicht mit GAME OVER" severity error;
        assert (score_r = 9 and msg_small = 3) or (score_l = 9 and msg_small = 4)
            report "YOU WIN / YOU LOSE falsch: " & integer'image(msg_small) severity error;
        report "Spiel vorbei: links " & integer'image(score_l) & " : rechts " & integer'image(score_r) &
               ", Richtungswechsel des Balls: " & integer'image(hits) & ", GAME OVER bei " & time'image(now);

        -- Start ist bei GAME OVER zuerst gesperrt
        send(x"39"); send(x"B9");
        wait for 100 us;
        assert is_over report "Start wirkt waehrend der Sperre" severity error;
        report "Sperre nach GAME OVER ok";

        -- Joystick los: nach Sperre und IDLE_SEC Demo, nach dem Demo-Spiel Titelbild
        send(x"FF"); send(x"00");
        wait on msg_big, demo until is_demo for 50 ms;
        assert is_demo report "nach GAME OVER keine Demo" severity error;
        report "Demo nach GAME OVER bei " & time'image(now);
        wait on msg_big, demo until is_title for 3 sec;
        assert is_title report "nach dem Demo-Spiel kein Titelbild" severity error;
        report "Demo-Spiel zu Ende, Titelbild bei " & time'image(now);

        assert dac_words > 100 and not dac_err report "DAC-Protokoll fehlerhaft" severity error;
        assert tone_words > 0 report "kein Ton ausgegeben" severity error;
        report "DAC ok: " & integer'image(dac_words) & " Woerter, " & integer'image(ldac_pulses) &
               " LDAC-Pulse, davon " & integer'image(tone_words) & " Woerter mit Ton";
        done <= true;
        std.env.stop;
        wait;
    end process;

    -- Kommandos an den AVR mitlesen
    P_TXMON: process
        type arr_t is array(0 to 3) of std_logic_vector(7 downto 0);
        constant EXP : arr_t := (x"80", x"01", x"12", x"14");
        variable b : std_logic_vector(7 downto 0);
    begin
        for n in 0 to 3 loop
            wait until falling_edge(txd);
            wait for BIT_T / 2;
            for i in 0 to 7 loop wait for BIT_T; b(i) := txd; end loop;
            wait for BIT_T;
            assert txd = '1' report "Stoppbit fehlt" severity error;
            assert b = EXP(n) report "TX-Byte " & integer'image(n) & " falsch" severity error;
        end loop;
        report "TX ok: 80 01 12 14";
        wait;
    end process;

    -- AD5302 mitlesen: 16 Bit je SYNCn-Phase, uebernommen mit fallender SCLK-Flanke
    P_DACMON: process
        variable w : std_logic_vector(15 downto 0);
        variable n : integer;
        variable expect_b : std_logic := '0';
    begin
        loop
            wait until falling_edge(dsync);
            n := 0;
            while dsync = '0' loop
                wait until falling_edge(dsclk) or rising_edge(dsync);
                if dsync = '0' and dsclk = '0' then
                    w := w(14 downto 0) & dsdata;
                    n := n + 1;
                end if;
            end loop;
            if n /= 16 or w(14 downto 12) /= "000" or w(15) /= expect_b then
                dac_err <= true;
                report "DAC-Wort falsch: " & integer'image(n) & " Bits" severity error;
            end if;
            expect_b := not expect_b;
            dac_words <= dac_words + 1;
            if w(11 downto 4) /= x"80" then tone_words <= tone_words + 1; end if;
        end loop;
    end process;

    P_LDAC: process
    begin
        wait until falling_edge(dldac);
        ldac_pulses <= ldac_pulses + 1;
    end process;
end architecture;
