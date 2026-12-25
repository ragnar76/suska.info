-- Testbench fuer den Gast am Boden: laeuft in der Vorfuehrung einmal durch.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_gast is
end entity;

architecture sim of tb_gast is
    signal clk16, rstc : std_logic := '0';
    signal rxd  : std_logic := '1';
    signal cfg  : std_logic_vector(1 to 10) := (others => '1');
    signal vr, vg, vb : std_logic_vector(9 downto 0);
    signal hs, vs, pclk, l4 : std_logic;
    signal done : boolean := false;
begin
    clk16 <= not clk16 after 31250 ps when not done;
    DUT: entity work.HIMMELSWACHT_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 1)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => vr, V_G => vg, V_B => vb, V_HSYNC => hs, V_VSYNC => vs, VDAC_CLK => pclk,
                 KEYB_RxD => rxd, KEYB_TxD => open,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4);

    process
        alias hold  is << signal .tb_gast.DUT.sim_hold : std_logic >>;
        alias gw_on is << signal .tb_gast.DUT.gw_on : std_logic >>;
        alias gw_x  is << signal .tb_gast.DUT.gw_x : integer range -128 to 767 >>;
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
        wait until gw_on = '1' for 2 sec;
        assert gw_on = '1' report "kein Gast" severity failure;
        report "Gast erscheint bei " & time'image(now);
        wait until gw_x = 200 or gw_on = '0' for 100 ms;
        assert gw_on = '1' and gw_x = 200 report "Gast nicht unterwegs" severity error;
        capture("gast.ppm");
        wait until gw_on = '0' for 100 ms;
        assert gw_on = '0' report "Gast geht nicht" severity error;
        report "fertig bei " & time'image(now);
        done <= true; std.env.stop; wait;
    end process;
end architecture;
