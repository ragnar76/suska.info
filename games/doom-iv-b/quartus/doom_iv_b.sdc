create_clock -period 62.500 -name CLK_IN6 [get_ports {CLK_IN6}]
derive_pll_clocks
derive_clock_uncertainty

set sys [get_clocks {*pll1|clk[1]}]
set pix [get_clocks {*pll1|clk[0]}]

# RAM_CLK am Pin, erzeugt aus dem voreilenden PLL-Ausgang
create_generated_clock -name RAM_CLK -source [get_pins -compatibility_mode {*pll1|clk[2]}] [get_ports {RAM_CLK}]

# SDRAM AS4C16M32SC-7: tIS 1,5 / tIH 0,8 / tAC(CL2) 6,0 / tOH 2,7 ns, Leiterbahn 0,1 bis 0,6 ns je Richtung
set ramout [get_ports {RAM_CSn RAM_RASn RAM_CASn RAM_WEn RAM_BA[*] RAM_ADR[*] RAM_DQMn[*] RAM_D[*]}]
set_output_delay -clock RAM_CLK -max  2.0 $ramout
set_output_delay -clock RAM_CLK -min -1.3 $ramout
set_input_delay  -clock RAM_CLK -max  7.2 [get_ports {RAM_D[*]}]
set_input_delay  -clock RAM_CLK -min  2.9 [get_ports {RAM_D[*]}]
# RAM_CLK laeuft voraus: die Daten werden erst an der uebernaechsten Flanke von clk uebernommen
set_multicycle_path -setup -from [get_clocks RAM_CLK] -to $sys 2

# Textspeicher: getrennte Takte, nur Anzeige
set_clock_groups -asynchronous -group $pix -group [list [get_clocks {*pll1|clk[1]}] [get_clocks {*pll1|clk[2]}] [get_clocks RAM_CLK]]

set_false_path -from [get_ports {RESETn RESET_COREn KEYB_RxD SDC1_CDn SDC1_WP SDC1_MISO}]
set_false_path -to   [get_ports {LED1 LED2 LED3 LED4 RAM_CKE KEYB_TxD MFP_TxD SDC1_CLK SDC1_MOSI SDC1_CSn SDC1_PWRn DAC_SCLK DAC_SYNCn DAC_SDATA DAC_LDACn}]
set_false_path -to   [get_ports {V_R[*] V_G[*] V_B[*] V_HSYNC V_VSYNC VDAC_CLK}]

# Einzelne Steuerbits zwischen System- und Pixeltakt, jeweils mit zwei Flipflops
set_false_path -to [get_registers {*VIDEO:I_VID|gs[0] *VIDEO:I_VID|ps[0] *SOC:I_SOC|pg_s[0]}]
