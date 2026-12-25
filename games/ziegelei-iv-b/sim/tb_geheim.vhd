-- Testbench fuer Cheats und versteckte Dinge, ohne SD-Karte:
-- Danksagung, Code mit Tasten und mit Joystick, Mauer ueberspringen,
-- Buchstabenmauer, keine Bestenliste nach einem Cheat, Eintrag ATA.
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
    DUT: entity work.ZIEGELEI_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 20)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => vr, V_G => vg, V_B => vb, V_HSYNC => hs, V_VSYNC => vs, VDAC_CLK => pclk,
                 KEYB_RxD => rxd, KEYB_TxD => open,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4);

    -- Toene und Namenseingaben zaehlen
    process
        alias clk is << signal .tb_geheim.DUT.clk : std_logic >>;
        alias st  is << signal .tb_geheim.DUT.snd_start : std_logic >>;
        alias id  is << signal .tb_geheim.DUT.snd_id : integer range 0 to 15 >>;
        alias en  is << signal .tb_geheim.DUT.hs_entry : std_logic >>;
    begin
        wait until rising_edge(clk);
        if st = '1' and id = 10 then n_egg <= n_egg + 1; end if;
        if st = '1' and id = 14 then n_code <= n_code + 1; end if;
        if en = '1' then n_entry <= n_entry + 1; end if;
    end process;

    process
        alias hold  is << signal .tb_geheim.DUT.sim_hold : std_logic >>;
        alias mode  is << signal .tb_geheim.DUT.mode : integer range 0 to 3 >>;
        alias lives is << signal .tb_geheim.DUT.lives : integer range 0 to 9 >>;
        alias level is << signal .tb_geheim.DUT.level : integer range 1 to 9 >>;
        alias cheated is << signal .tb_geheim.DUT.cheated : std_logic >>;
        alias cred  is << signal .tb_geheim.DUT.sec_cred : std_logic >>;
        alias hs_entry is << signal .tb_geheim.DUT.hs_entry : std_logic >>;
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
        -- Alle Baelle verlieren. Der Schlaeger wechselt die Seite, sonst kann
        -- der Ball endlos senkrecht auf ihn prallen.
        procedure play_out is
        begin
            for i in 1 to 150 loop
                exit when mode = 3;
                key(x"39");
                if i mod 2 = 0 then key(x"4B"); else key(x"4D"); end if;
            end loop;
            assert mode = 3 report "kein GAME OVER" severity error;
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
        wait until l4 = '0'; wait for 5 ms;

        key(x"62");
        assert cred = '1' and mode = 0 report "keine Danksagung" severity error;
        capture("danke.ppm");
        key(x"23");
        assert cred = '0' report "Danksagung bleibt" severity error;

        -- falsche Folge: normales Spiel
        for i in 0 to 6 loop key(K_CODE(i)); end loop;
        key(x"48"); key(x"39"); wait for 200 us;
        assert mode = 1 and lives = 3 and cheated = '0' and n_code = 0 report "falscher Code wirkt" severity error;
        -- unvollstaendige Folge ueberspringt nichts
        key(x"1E"); key(x"13"); key(x"32"); key(x"31");
        assert level = 1 and cheated = '0' report "falsche Folge wirkt" severity error;
        play_out;
        -- ein regulaeres Ergebnis kommt in die Liste; Name ATA mit dem Driving Controller
        wait until hs_entry = '1' for 20 ms;
        assert hs_entry = '1' report "keine Namenseingabe" severity error;
        wait for 2 ms; key(x"39");
        for i in GRAY'range loop send(x"FF"); send(GRAY(i)); end loop;
        wait for 1 ms; key(x"39"); wait for 1 ms; key(x"39"); wait for 1 ms;
        assert hs_entry = '0' and n_egg = 1 report "ATA nicht erkannt" severity error;
        capture("ata.ppm");
        report "ATA ok";

        -- Reset (loescht auch die Erkennung des Driving Controllers), Code mit dem Joystick
        rstc <= '0'; wait for 10 us; rstc <= '1'; wait for 40 ms;
        n := n_code;
        for i in J_CODE'range loop
            send(x"FF"); send(J_CODE(i)); send(x"FF"); send(x"00");
        end loop;
        assert n_code = n + 1 report "Code mit Joystick nicht erkannt" severity error;
        send(x"FF"); send(x"80"); send(x"FF"); send(x"00");
        assert mode = 1 and lives = 9 and cheated = '1' report "Joystick-Code wirkt nicht" severity error;
        n := n_entry;
        for k in 2 to 5 loop
            for i in K_SKIP'range loop key(K_SKIP(i)); end loop;
            assert level = k report "Mauer nicht uebersprungen" severity error;
        end loop;
        capture("mauer.ppm");
        report "Mauern uebersprungen";
        play_out;
        wait for 10 ms;
        assert n_entry = n report "Cheat kommt in die Bestenliste" severity error;

        -- neues Spiel ist wieder sauber; Code mit Tasten vom Titelbild aus
        key(x"39"); wait for 200 us;
        assert mode = 1 and lives = 3 and cheated = '0' report "Cheat bleibt aktiv" severity error;
        rstc <= '0'; wait for 10 us; rstc <= '1'; wait for 40 ms;
        for i in K_CODE'range loop key(K_CODE(i)); end loop;
        key(x"30"); key(x"1E"); key(x"39"); wait for 200 us;
        assert mode = 1 and lives = 9 and cheated = '1' report "Tasten-Code wirkt nicht" severity error;
        report "fertig bei " & time'image(now);
        done <= true; std.env.stop; wait;
    end process;
end architecture;
