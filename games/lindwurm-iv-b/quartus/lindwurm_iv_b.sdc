create_clock -period 62.500 -name CLK_IN6 [get_ports {CLK_IN6}]
derive_pll_clocks
derive_clock_uncertainty


# Asynchrone bzw. langsame Signale
set_false_path -from [get_ports {RESETn RESET_COREn CONFIG[*] KEYB_RxD}]
set_false_path -to   [get_ports {LED1 LED2 LED3 LED4 KEYB_TxD DAC_SCLK DAC_SDATA DAC_SYNCn DAC_LDACn}]
# Video: Ausgabe aus Fast Output Registern, Takt VDAC_CLK ist der invertierte Pixeltakt
set_false_path -to   [get_ports {V_R[*] V_G[*] V_B[*] V_HSYNC V_VSYNC VDAC_CLK}]
