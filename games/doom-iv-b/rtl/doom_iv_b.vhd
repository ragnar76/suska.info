-- Top-Level des Doom-Cores fuer die Suska-IV-B: PLL, Reset, SOC.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity DOOM_IV_B is
    port(
        CLK_IN6, RESET_COREn, RESETn : in std_logic;
        RAM_CLK, RAM_CKE, RAM_CSn, RAM_RASn, RAM_CASn, RAM_WEn : out std_logic;
        RAM_BA   : out std_logic_vector(1 downto 0);
        RAM_ADR  : out std_logic_vector(12 downto 0);
        RAM_DQMn : out std_logic_vector(3 downto 0);
        RAM_D    : inout std_logic_vector(31 downto 0);
        V_R, V_G, V_B : out std_logic_vector(9 downto 0);
        V_HSYNC, V_VSYNC, VDAC_CLK : out std_logic;
        KEYB_RxD : in  std_logic;
        KEYB_TxD : out std_logic;
        MFP_TxD  : out std_logic;
        SDC1_WP, SDC1_CDn, SDC1_MISO : in std_logic;
        SDC1_PWRn, SDC1_CSn, SDC1_CLK, SDC1_MOSI : out std_logic;
        DAC_SCLK, DAC_SDATA, DAC_SYNCn, DAC_LDACn : out std_logic;
        LED1, LED2, LED3, LED4 : out std_logic
    );
end entity;

architecture rtl of DOOM_IV_B is
    component PLL_SYS is
        port(areset, inclk0 : in std_logic; c0, c1, c2, locked : out std_logic);
    end component;
    signal pclk, clk, locked : std_logic;
    signal rc, rs, rp : std_logic_vector(1 downto 0) := "00";
    signal rst, prst : std_logic := '1';
    signal dq_o, dq_oe : std_logic_vector(31 downto 0);
    signal led : std_logic_vector(2 downto 0);
begin
    I_PLL: PLL_SYS port map(areset => '0', inclk0 => CLK_IN6, c0 => pclk, c1 => clk, c2 => RAM_CLK, locked => locked);
    VDAC_CLK <= not pclk;
    LED1 <= led(0); LED2 <= led(1); LED3 <= led(2); LED4 <= not locked;
    process(clk) begin
        if rising_edge(clk) then
            rc <= rc(0) & RESET_COREn; rs <= rs(0) & RESETn;
            rst <= not (rc(1) and rs(1) and locked);
        end if;
    end process;
    process(pclk) begin
        if rising_edge(pclk) then rp <= rp(0) & locked; prst <= not rp(1); end if;
    end process;
    G_DQ: for i in 0 to 31 generate
        RAM_D(i) <= dq_o(i) when dq_oe(i) = '1' else 'Z';
    end generate;
    I_SOC: entity work.SOC
        port map(clk => clk, rst_i => rst, pclk => pclk, prst => prst,
                 RAM_CKE => RAM_CKE, RAM_CSn => RAM_CSn, RAM_RASn => RAM_RASn, RAM_CASn => RAM_CASn, RAM_WEn => RAM_WEn,
                 RAM_BA => RAM_BA, RAM_ADR => RAM_ADR, RAM_DQMn => RAM_DQMn, RAM_DI => RAM_D, RAM_DO => dq_o, RAM_DOE => dq_oe,
                 V_R => V_R, V_G => V_G, V_B => V_B, V_HSYNC => V_HSYNC, V_VSYNC => V_VSYNC,
                 KEYB_RxD => KEYB_RxD, KEYB_TxD => KEYB_TxD, UART_TxD => MFP_TxD, SD_CDn => SDC1_CDn, SD_WP => SDC1_WP, SD_MISO => SDC1_MISO,
                 SD_PWRn => SDC1_PWRn, SD_CSn => SDC1_CSn, SD_CLK => SDC1_CLK, SD_MOSI => SDC1_MOSI, sim_mode => "00",
                 DAC_SCLK => DAC_SCLK, DAC_SDATA => DAC_SDATA, DAC_SYNCn => DAC_SYNCn, DAC_LDACn => DAC_LDACn, snd_l => open, snd_r => open, snd_stb => open,
                 led => led, sim_we => open, sim_dat => open);
end architecture;
