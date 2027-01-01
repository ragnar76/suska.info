-- PLL aus CLK_IN6 (16 MHz), alle Takte aus einem VCO mit 1032 MHz:
--   c0 : Pixeltakt   16 * 129 / 82 = 25,171 MHz
--   c1 : Systemtakt  16 * 129 / 32 = 64,5 MHz
--   c2 : RAM_CLK     wie c1, laeuft 3 ns voraus

library ieee;
use ieee.std_logic_1164.all;

library altera_mf;

entity PLL_SYS is
    port(
        areset : in  std_logic;
        inclk0 : in  std_logic;  -- 16 MHz
        c0, c1, c2 : out std_logic;
        locked : out std_logic
    );
end entity PLL_SYS;

architecture rtl of PLL_SYS is
    -- Eigene Komponentendeklaration wie im MegaWizard-Code (vgl. 2K26A/sim/68K30/sys_pll.vhd):
    -- nur die hier benutzten Generics. Mit altera_mf_components werden alle Generics samt
    -- Default 0 (c0_high, m, ...) mitgegeben, und Quartus berechnet die PLL nicht mehr.
    component altpll
        generic(
            bandwidth_type          : STRING;
            clk0_divide_by          : NATURAL;
            clk0_multiply_by        : NATURAL;
            clk0_duty_cycle         : NATURAL;
            clk0_phase_shift        : STRING;
            clk1_divide_by          : NATURAL;
            clk1_multiply_by        : NATURAL;
            clk1_duty_cycle         : NATURAL;
            clk1_phase_shift        : STRING;
            clk2_divide_by          : NATURAL;
            clk2_multiply_by        : NATURAL;
            clk2_duty_cycle         : NATURAL;
            clk2_phase_shift        : STRING;
            compensate_clock        : STRING;
            inclk0_input_frequency  : NATURAL;
            intended_device_family  : STRING;
            lpm_hint                : STRING;
            lpm_type                : STRING;
            operation_mode          : STRING;
            pll_type                : STRING;
            port_activeclock        : STRING;
            port_areset             : STRING;
            port_clkbad0            : STRING;
            port_clkbad1            : STRING;
            port_clkloss            : STRING;
            port_clkswitch          : STRING;
            port_configupdate       : STRING;
            port_fbin               : STRING;
            port_inclk0             : STRING;
            port_inclk1             : STRING;
            port_locked             : STRING;
            port_pfdena             : STRING;
            port_phasecounterselect : STRING;
            port_phasedone          : STRING;
            port_phasestep          : STRING;
            port_phaseupdown        : STRING;
            port_pllena             : STRING;
            port_scanaclr           : STRING;
            port_scanclk            : STRING;
            port_scanclkena         : STRING;
            port_scandata           : STRING;
            port_scandataout        : STRING;
            port_scandone           : STRING;
            port_scanread           : STRING;
            port_scanwrite          : STRING;
            port_clk0               : STRING;
            port_clk1               : STRING;
            port_clk2               : STRING;
            port_clk3               : STRING;
            port_clk4               : STRING;
            port_clk5               : STRING;
            port_clkena0            : STRING;
            port_clkena1            : STRING;
            port_clkena2            : STRING;
            port_clkena3            : STRING;
            port_clkena4            : STRING;
            port_clkena5            : STRING;
            port_extclk0            : STRING;
            port_extclk1            : STRING;
            port_extclk2            : STRING;
            port_extclk3            : STRING;
            width_clock             : NATURAL
        );
        port(
            areset : in  std_logic;
            inclk  : in  std_logic_vector(1 downto 0);
            clk    : out std_logic_vector(4 downto 0);
            locked : out std_logic
        );
    end component;

    signal inclk : std_logic_vector(1 downto 0);
    signal clk   : std_logic_vector(4 downto 0);
begin
    inclk <= '0' & inclk0;
    c0    <= clk(0);
    c1    <= clk(1);
    c2    <= clk(2);

    I_PLL: altpll
        generic map(
            bandwidth_type          => "AUTO",
            clk0_divide_by          => 82,
            clk0_multiply_by        => 129,
            clk0_duty_cycle         => 50,
            clk0_phase_shift        => "0",
            clk1_divide_by          => 32,
            clk1_multiply_by        => 129,
            clk1_duty_cycle         => 50,
            clk1_phase_shift        => "0",
            clk2_divide_by          => 32,
            clk2_multiply_by        => 129,
            clk2_duty_cycle         => 50,
            clk2_phase_shift        => "-3000",
            compensate_clock        => "CLK1",
            inclk0_input_frequency  => 62500, -- ps, 16 MHz
            intended_device_family  => "Cyclone 10 LP",
            lpm_hint                => "CBX_MODULE_PREFIX=PLL_SYS",
            lpm_type                => "altpll",
            operation_mode          => "NORMAL",
            pll_type                => "AUTO",
            -- Alle Ports ausdruecklich angeben, wie es der MegaWizard tut (vgl. 2K26A/sim/68K30/sys_pll.vhd).
            -- Sonst bleibt z. B. port_extclk0 auf PORT_CONNECTIVITY und Quartus waehlt einen PLL-Typ,
            -- den der Cyclone 10 LP nicht hat.
            port_activeclock        => "PORT_UNUSED",
            port_areset             => "PORT_USED",
            port_clkbad0            => "PORT_UNUSED",
            port_clkbad1            => "PORT_UNUSED",
            port_clkloss            => "PORT_UNUSED",
            port_clkswitch          => "PORT_UNUSED",
            port_configupdate       => "PORT_UNUSED",
            port_fbin               => "PORT_UNUSED",
            port_inclk0             => "PORT_USED",
            port_inclk1             => "PORT_UNUSED",
            port_locked             => "PORT_USED",
            port_pfdena             => "PORT_UNUSED",
            port_phasecounterselect => "PORT_UNUSED",
            port_phasedone          => "PORT_UNUSED",
            port_phasestep          => "PORT_UNUSED",
            port_phaseupdown        => "PORT_UNUSED",
            port_pllena             => "PORT_UNUSED",
            port_scanaclr           => "PORT_UNUSED",
            port_scanclk            => "PORT_UNUSED",
            port_scanclkena         => "PORT_UNUSED",
            port_scandata           => "PORT_UNUSED",
            port_scandataout        => "PORT_UNUSED",
            port_scandone           => "PORT_UNUSED",
            port_scanread           => "PORT_UNUSED",
            port_scanwrite          => "PORT_UNUSED",
            port_clk0               => "PORT_USED",
            port_clk1               => "PORT_USED",
            port_clk2               => "PORT_USED",
            port_clk3               => "PORT_UNUSED",
            port_clk4               => "PORT_UNUSED",
            port_clk5               => "PORT_UNUSED",
            port_clkena0            => "PORT_UNUSED",
            port_clkena1            => "PORT_UNUSED",
            port_clkena2            => "PORT_UNUSED",
            port_clkena3            => "PORT_UNUSED",
            port_clkena4            => "PORT_UNUSED",
            port_clkena5            => "PORT_UNUSED",
            port_extclk0            => "PORT_UNUSED",
            port_extclk1            => "PORT_UNUSED",
            port_extclk2            => "PORT_UNUSED",
            port_extclk3            => "PORT_UNUSED",
            width_clock             => 5
        )
        port map(
            areset => areset,
            inclk  => inclk,
            clk    => clk,
            locked => locked
        );
end architecture rtl;
