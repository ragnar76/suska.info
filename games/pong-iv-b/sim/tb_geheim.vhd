-- Testbench fuer Cheat und versteckte Dinge:
-- Danksagung, langer Schlaeger, Siegesmelodie bei 9:0.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_geheim is
end entity;

architecture sim of tb_geheim is
    signal clk16, rstc : std_logic := '0';
    signal rxd  : std_logic := '1';
    signal cfg  : std_logic_vector(1 to 10) := (others => '1');
    signal vr, vg, vb : std_logic_vector(9 downto 0);
    signal hs, vs, pclk, l4 : std_logic;
    signal done : boolean := false;
    signal n_egg, n_code, n_entry : integer := 0;
    constant BIT_T : time := 128 us;
begin
    clk16 <= not clk16 after 31250 ps when not done;
    DUT: entity work.PONG_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 20)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => vr, V_G => vg, V_B => vb, V_HSYNC => hs, V_VSYNC => vs, VDAC_CLK => pclk,
                 KEYB_RxD => rxd, KEYB_TxD => open,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4);

    process
        alias clk is << signal .tb_geheim.DUT.clk : std_logic >>;
        alias sw  is << signal .tb_geheim.DUT.snd_win : std_logic >>;
        alias sc  is << signal .tb_geheim.DUT.snd_code : std_logic >>;
        alias seq is << signal .tb_geheim.DUT.I_SOUND.seq : integer range 0 to 10 >>;
    begin
        wait until rising_edge(clk);
        if sw = '1' then n_egg <= n_egg + 1; end if;
        if sc = '1' then n_code <= n_code + 1; end if;
        if seq = 8 then n_entry <= 1; end if; -- letzter Ton der Melodie erreicht
    end process;

    process
        alias hold  is << signal .tb_geheim.DUT.sim_hold : std_logic >>;
        alias rph   is << signal .tb_geheim.DUT.rph : integer range 64 to 112 >>;
        alias cred  is << signal .tb_geheim.DUT.sec_cred : std_logic >>;
        alias msg_big is << signal .tb_geheim.DUT.msg_big : integer range 0 to 15 >>;
        alias score_l is << signal .tb_geheim.DUT.score_l : integer range 0 to 9 >>;
        alias score_r is << signal .tb_geheim.DUT.score_r : integer range 0 to 9 >>;
        alias bx is << signal .tb_geheim.DUT.bx : integer range -32 to 703 >>;
        alias vx is << signal .tb_geheim.DUT.vx : integer range -9 to 9 >>;
        type gray_t is array (0 to 8) of std_logic_vector(7 downto 0);
        constant GRAY : gray_t := (x"01", x"03", x"02", x"00", x"01", x"03", x"02", x"00", x"01");
        type b_t is array (natural range <>) of std_logic_vector(7 downto 0);
        constant K_CODE : b_t := (x"48", x"48", x"50", x"50", x"4B", x"4D", x"4B", x"4D");
        constant J_CODE : b_t := (x"01", x"01", x"02", x"02", x"04", x"08", x"04", x"08");
        constant K_SKIP : b_t := (x"1E", x"13", x"32", x"17", x"31");
        variable n : integer;
        procedure send(b : std_logic_vector(7 downto 0)) is
        begin
            rxd <= '0'; wait for BIT_T;
            for i in 0 to 7 loop rxd <= b(i); wait for BIT_T; end loop;
            rxd <= '1'; wait for BIT_T;
        end procedure;
        procedure key(k : std_logic_vector(7 downto 0)) is
        begin
            send(k); send(k or x"80");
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
        -- Ball mehrmals links ins Aus setzen, bis das Spiel gewonnen ist
        procedure win(l : integer) is
        begin
            score_l <= force l;
            for i in 1 to 9 loop
                bx <= force -8; vx <= force -4;
                wait until score_r = i for 20 ms;
            end loop;
            bx <= release; vx <= release; score_l <= release;
            wait for 200 us;
            assert msg_big = 1 and score_r = 9 report "kein Sieg" severity error;
        end procedure;
    begin
        wait for 1 us; rstc <= '1';
        wait until l4 = '0'; wait for 5 ms;
        key(x"62");
        assert cred = '1' report "keine Danksagung" severity error;
        capture("danke.ppm");
        key(x"23");
        assert cred = '0' report "Danksagung bleibt" severity error;
        for i in 0 to 6 loop key(K_CODE(i)); end loop;
        key(x"48"); key(x"39"); wait for 200 us;
        assert rph = 64 and n_code = 0 and msg_big = 0 report "falscher Code wirkt" severity error;
        win(0);
        wait for 5 ms;
        assert n_egg = 1 and n_entry = 1 report "keine Siegesmelodie" severity error;
        wait for 5 ms; key(x"39"); wait for 200 us;
        win(1);
        assert n_egg = 1 report "Melodie bei 9:1" severity error;

        rstc <= '0'; wait for 10 us; rstc <= '1'; wait for 40 ms;
        for i in J_CODE'range loop
            send(x"FF"); send(J_CODE(i)); send(x"FF"); send(x"00");
        end loop;
        assert n_code = 1 report "Code mit Joystick nicht erkannt" severity error;
        send(x"FF"); send(x"80"); send(x"FF"); send(x"02"); wait for 5 ms;
        assert rph = 112 report "Joystick-Code wirkt nicht" severity error;
        capture("cheat.ppm");
        send(x"FF"); send(x"00");
        win(0);
        assert n_egg = 1 report "Melodie trotz Cheat" severity error;
        wait for 10 ms; key(x"39"); wait for 200 us;
        assert rph = 64 report "Cheat bleibt aktiv" severity error;
        rstc <= '0'; wait for 10 us; rstc <= '1'; wait for 40 ms;
        for i in K_CODE'range loop key(K_CODE(i)); end loop;
        key(x"30"); key(x"1E"); key(x"39"); wait for 200 us;
        assert rph = 112 report "Tasten-Code wirkt nicht" severity error;
        report "fertig bei " & time'image(now);
        done <= true; std.env.stop; wait;
    end process;
end architecture;
