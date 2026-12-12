-- Screenshots aus der Simulation (GHDL, VHDL-2008).
-- Zeichnet zwei Bilder als PPM (P3) auf: das Titelbild und eine Szene aus
-- der Vorfuehrung. SIM_FAST_TICK laesst das Spiel schnell bis zur
-- gewuenschten Szene laufen; sim_hold schaltet dann auf einen Spieltakt
-- pro Bild zurueck. Weil der Bildspeicher erst gezeichnet und dann
-- angezeigt wird, wartet capture zwei Bilder, bevor es aufzeichnet.
-- Umwandeln z. B. mit
--   convert titel.ppm titel.png
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_screenshot is
end entity;

architecture sim of tb_screenshot is
    signal clk16 : std_logic := '0';
    signal rstc  : std_logic := '0';
    signal cfg   : std_logic_vector(1 to 10) := (others => '1');
    signal vr, vg, vb : std_logic_vector(9 downto 0);
    signal hs, vs, pclk, l4 : std_logic;
    signal done  : boolean := false;

    function popcount(v : std_logic_vector) return integer is
        variable n : integer := 0;
    begin
        for i in v'range loop if v(i) = '1' then n := n + 1; end if; end loop;
        return n;
    end function;
begin
    clk16 <= not clk16 after 31250 ps when not done;

    DUT: entity work.SPINNENNETZ_IV_B
        generic map(INIT_WAIT_FRAMES => 2, SIM_FAST_TICK => true, IDLE_SEC => 2)
        port map(CLK_IN6 => clk16, RESET_COREn => rstc, RESETn => '1', CONFIG => cfg,
                 V_R => vr, V_G => vg, V_B => vb, V_HSYNC => hs, V_VSYNC => vs, VDAC_CLK => pclk,
                 KEYB_RxD => '1', KEYB_TxD => open,
                 DAC_SCLK => open, DAC_SDATA => open, DAC_SYNCn => open, DAC_LDACn => open,
                 LED1 => open, LED2 => open, LED3 => open, LED4 => l4);

    P_MAIN: process
        alias hold      is << signal .tb_screenshot.DUT.sim_hold  : std_logic >>;
        alias msg_big   is << signal .tb_screenshot.DUT.msg_big   : integer range 0 to 15 >>;
        alias msg_small is << signal .tb_screenshot.DUT.msg_small : integer range 0 to 15 >>;
        alias e_on      is << signal .tb_screenshot.DUT.e_on      : std_logic_vector(0 to 11) >>;
        alias p_on      is << signal .tb_screenshot.DUT.p_on      : std_logic_vector(0 to 5) >>;
        alias x_on      is << signal .tb_screenshot.DUT.x_on      : std_logic_vector(0 to 5) >>;
        alias wave      is << signal .tb_screenshot.DUT.wave      : integer range 1 to 99 >>;
        alias over      is << signal .tb_screenshot.DUT.over      : std_logic >>;
        alias draw_last is << signal .tb_screenshot.DUT.draw_last : integer range 0 to 1048575 >>;
        alias draw_max  is << signal .tb_screenshot.DUT.draw_max  : integer range 0 to 1048575 >>;
        -- zwei Bilder abwarten (zeichnen, anzeigen), dann ein ganzes Bild aufzeichnen
        procedure capture(name : string) is
            file f : text;
            variable l : line;
            variable n : integer := 0;
        begin
            for i in 1 to 2 loop
                wait until vs = '0';
                wait until vs = '1';
            end loop;
            file_open(f, name, write_mode);
            write(l, string'("P3")); writeline(f, l);
            write(l, string'("640 480 255")); writeline(f, l);
            wait until vs = '0';
            wait until vs = '1';
            while n < 640 * 480 loop
                wait until rising_edge(pclk);
                if vb(9) = '1' then
                    write(l, to_integer(unsigned(vr(7 downto 0)))); write(l, ' ');
                    write(l, to_integer(unsigned(vg(7 downto 0)))); write(l, ' ');
                    write(l, to_integer(unsigned(vb(7 downto 0))));
                    writeline(f, l);
                    n := n + 1;
                end if;
            end loop;
            file_close(f);
            report "Bild " & name & " geschrieben bei " & time'image(now) & ", Zeichnen zuletzt " &
                   integer'image(draw_last) & " Takte, hoechstens " & integer'image(draw_max);
        end procedure;
    begin
        wait for 1 us;
        rstc <= '1';
        wait until l4 = '0';
        wait until msg_big /= 0 and msg_small = 2 for 50 ms;
        hold <= '1';
        capture("titel.ppm");
        hold <= '0';
        wait for 1 us;
        -- Vorfuehrung: moeglichst ab Welle 2, viele Gegner, Schuesse unterwegs, Text aus
        wait until over = '0' and msg_big = 0 and msg_small = 0 and wave >= 2 and popcount(e_on) >= 5 and
                   p_on /= "000000" and x_on /= "000000" for 2 sec;
        if wave < 2 or popcount(e_on) < 5 then
            wait until over = '0' and msg_big = 0 and msg_small = 0 and popcount(e_on) >= 4 and p_on /= "000000" for 1 sec;
        end if;
        report "Szene: Welle " & integer'image(wave) & ", Gegner " & integer'image(popcount(e_on));
        hold <= '1';
        capture("spiel.ppm");
        done <= true;
        std.env.stop;
        wait;
    end process;
end architecture;
