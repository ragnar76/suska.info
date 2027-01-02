------------------------------------------------------------------------
-- RISC-V-System: VexRiscv, Start-ROM, SDRAM, Textbild, Register.
--   0x00000000  Start-ROM, 16 KB (nur lesen)
--   0x40000000  SDRAM, 64 MB (ueber die Caches, Schreiben geht durch)
--   0x80000000  Textbild 40 x 30: ein Zeichen je Wort, Farbe(7..6) Zeichen(5..0)
--   0x80010000  CYCLES  Takte seit dem Start (lesen)
--   0x80010004  MILLIS  Millisekunden seit dem Start (lesen)
--   0x80010008  INFO    Bit 0: Simulation, Bit 1: Dateien schon im RAM,
--                       Bit 31..16: Takt in 100 kHz (lesen)
--   0x8001000C  LED     Bit 0..2 = LED1..LED3
--   0x80010010  SIMOUT  Zeichen fuer die Simulation, Bit 31 beendet sie
--   0x80010014  VIDEO   Bit 0: Grafik; lesen: Bit 2 Zeichenwerk beschaeftigt
--   0x80010018  KBD     Byte vom AVR, Bit 8 = gueltig, Lesen holt das naechste
--   0x8001001C  UART    schreiben: Zeichen senden (38400 Baud, 8N1); lesen: Bit 0 = alles gesendet
--   0x80010020  SPI8    schreiben: Byte senden; lesen: Ergebnis
--   0x80010024  SPI32   schreiben: vier Bytes lesen; lesen: Ergebnis
--   0x80010028  SPICTL  schreiben: Bit 0 CSn, 1 PWRn, 2 CRC loeschen, 15..8 Teiler
--                       lesen: Bit 0 beschaeftigt, 1 CDn, 2 Schreibschutz, 31..16 CRC
--   0x8001002C  SOUND   schreiben: Bit 0 Ton an, 15..8 Musiklautstaerke; lesen: Position im Ring
--   0x80010034  DIVR    schreiben: 0xFFFFFFFF / Wert beginnen; lesen: Ergebnis (wartet)
--   0x80010038  DIVH    obere 32 Bit, 0x8001003C DIVL untere 32 Bit des Zaehlers
--   0x80010008  DIVD    schreiben: Zaehler / Wert beginnen (obere Haelfte kleiner als der Nenner)
--   0x80010030  IRQACK  schreiben: Zeitgeber-Interrupt (alle 4 ms) quittieren
--   0x80014000  Ton: Ringspeicher und Synthesizer, siehe sound.vhd
--   0x80012000  Palette 256 x RGB888
--   0x80018000  Auftraege fuer das Zeichenwerk, je vier Worte, siehe draw.vhd
--   0x8001C000  Farbtabellen fuer das Zeichenwerk, 34 x 256 Byte
--   0x80020000  Bildspeicher Seite 0, 0x80030000 Seite 1 (nur ganze Worte)
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SOC is
    generic(
        CLK_KHZ     : integer := 86000;
        HDMI_FORMAT : boolean := true
    );
    port(
        clk, rst_i, pclk, prst : in std_logic;
        RAM_CKE, RAM_CSn, RAM_RASn, RAM_CASn, RAM_WEn : out std_logic;
        RAM_BA   : out std_logic_vector(1 downto 0);
        RAM_ADR  : out std_logic_vector(12 downto 0);
        RAM_DQMn : out std_logic_vector(3 downto 0);
        RAM_DI   : in  std_logic_vector(31 downto 0);
        RAM_DO, RAM_DOE : out std_logic_vector(31 downto 0);
        V_R, V_G, V_B : out std_logic_vector(9 downto 0);
        V_HSYNC, V_VSYNC : out std_logic;
        KEYB_RxD : in  std_logic;
        KEYB_TxD : out std_logic;
        UART_TxD : out std_logic;
        SD_CDn, SD_WP, SD_MISO : in std_logic;
        SD_PWRn, SD_CSn, SD_CLK, SD_MOSI : out std_logic;
        sim_mode : in  std_logic_vector(1 downto 0);
        led      : out std_logic_vector(2 downto 0);
        DAC_SCLK, DAC_SDATA, DAC_SYNCn, DAC_LDACn : out std_logic;
        snd_l, snd_r : out std_logic_vector(15 downto 0);
        snd_stb  : out std_logic;
        sim_we   : out std_logic;
        sim_dat  : out std_logic_vector(31 downto 0)
    );
end entity;

architecture rtl of SOC is
    component cpu_wrap is
        port(clk, reset, irq : in std_logic;
             i_stb : out std_logic; i_adr : out std_logic_vector(29 downto 0); i_cti : out std_logic_vector(2 downto 0);
             i_ack : in std_logic; i_dat : in std_logic_vector(31 downto 0);
             d_stb, d_we : out std_logic; d_adr : out std_logic_vector(29 downto 0); d_cti : out std_logic_vector(2 downto 0);
             d_sel : out std_logic_vector(3 downto 0); d_wdat : out std_logic_vector(31 downto 0);
             d_ack : in std_logic; d_dat : in std_logic_vector(31 downto 0));
    end component;
    component boot_rom is
        port(clk : in std_logic; a_adr, b_adr : in std_logic_vector(11 downto 0); a_q, b_q : out std_logic_vector(31 downto 0));
    end component;
    subtype w32 is std_logic_vector(31 downto 0);

    signal i_stb, i_ack, d_stb, d_we, d_ack : std_logic;
    signal i_adr, d_adr : std_logic_vector(29 downto 0);
    signal i_cti, d_cti : std_logic_vector(2 downto 0);
    signal d_sel : std_logic_vector(3 downto 0);
    signal i_dat, d_dat, d_wdat : w32;

    -- Start-ROM
    signal i_rom, d_rom : w32;
    signal io_q : w32 := (others => '0');
    signal i_rack, d_rack, d_ioack : std_logic := '0';
    signal i_mem, d_mem, d_io, d_isrom, i_isrom : std_logic;

    -- Weg zum SDRAM: ein Auftrag zur Zeit, Schreiben wird sofort quittiert
    type st_t is (B_IDLE, B_REQ, B_WR, B_RD);
    signal st     : st_t := B_IDLE;
    signal src_d, src_i, src_z : std_logic := '0';         -- Auftraggeber: Daten, Befehle, Zeichenwerk
    signal last_z, g_z : std_logic := '0';
    signal z_req, z_gnt, z_push, z_full, z_busy, z_cm, z_cw, fb_sel : std_logic := '0';
    signal z_addr : std_logic_vector(23 downto 0);
    signal z_q, z_fd : std_logic_vector(31 downto 0);
    signal z_fa : std_logic_vector(14 downto 0);
    signal d_wait, d_fb, d_post, d_reg : std_logic;
    -- Divisionswerk: 64 durch 32 Bit, ein Bit je Takt
    signal dv_n    : integer range 0 to 32 := 0;
    signal dv_run  : std_logic := '0';
    signal dv_r, dv_l, dv_b : unsigned(31 downto 0) := (others => '0');
    signal m_we   : std_logic := '0';
    signal m_addr : std_logic_vector(23 downto 0) := (others => '0');
    signal m_len  : std_logic_vector(2 downto 0) := "000";
    signal m_wd, m_rd : w32 := (others => '0');
    signal m_be   : std_logic_vector(3 downto 0) := "0000";
    signal m_req, m_ready, m_wnext, m_rvalid, m_rlast : std_logic;

    signal cyc, ms : unsigned(31 downto 0) := (others => '0');
    signal ms_c    : integer range 0 to CLK_KHZ - 1 := 0;
    signal t_we, p_we, z_fw : std_logic := '0';
    signal v_a     : std_logic_vector(14 downto 0) := (others => '0');
    signal v_d     : w32 := (others => '0');
    signal gfx, page, page_act : std_logic := '0';
    signal pg_s    : std_logic_vector(1 downto 0) := "00";
    -- Tastatur
    type fifo_t is array (0 to 63) of std_logic_vector(7 downto 0);
    signal fifo    : fifo_t := (others => (others => '0'));
    signal fw, fr  : unsigned(5 downto 0) := (others => '0');
    signal k_stb, tick16 : std_logic := '0';
    signal k_byte  : std_logic_vector(7 downto 0);
    signal u_we, u_empty : std_logic := '0';
    -- SD-Karte
    signal s8, s32, s_busy, crc_clr : std_logic := '0';
    signal s_tx    : std_logic_vector(7 downto 0) := x"FF";
    signal s_half  : std_logic_vector(7 downto 0) := x"FF";
    signal s_rx    : w32;
    signal s_crc   : std_logic_vector(15 downto 0);
    -- Ton und Zeitgeber
    signal a_we, a_en, irq : std_logic := '0';
    signal a_gain  : std_logic_vector(7 downto 0) := (others => '0');
    signal a_pos   : std_logic_vector(9 downto 0);
    signal cd_s, wp_s : std_logic_vector(1 downto 0) := "11";
    -- Neustart: Register oder Strg+Alt+Entf (Atari-Scancodes 1D, 38, 53), unabhaengig vom Programm
    signal keys    : std_logic_vector(0 to 127);
    signal rst     : std_logic := '1';
    signal restart    : std_logic := '0';
    signal rst_c   : integer range 0 to 255 := 255;
begin
    process(clk) begin
        if rising_edge(clk) then
            rst <= '0';
            if rst_i = '1' or restart = '1' or (keys(16#1D#) = '1' and keys(16#38#) = '1' and keys(16#53#) = '1') then rst_c <= 255; rst <= '1';
            elsif rst_c /= 0 then rst_c <= rst_c - 1; rst <= '1'; end if;
        end if;
    end process;
    I_CPU: cpu_wrap port map(clk => clk, reset => rst, irq => irq,
        i_stb => i_stb, i_adr => i_adr, i_cti => i_cti, i_ack => i_ack, i_dat => i_dat,
        d_stb => d_stb, d_we => d_we, d_adr => d_adr, d_cti => d_cti, d_sel => d_sel, d_wdat => d_wdat, d_ack => d_ack, d_dat => d_dat);

    i_mem   <= i_stb and i_adr(28) and not i_adr(29);
    i_isrom <= i_stb and not i_adr(28) and not i_adr(29);
    d_mem   <= d_stb and d_adr(28) and not d_adr(29);
    d_isrom <= d_stb and not d_adr(28) and not d_adr(29);
    d_io    <= d_stb and d_adr(29);

    i_ack <= i_rack or (m_rvalid and src_i);
    i_dat <= i_rom when i_rack = '1' else m_rd;
    -- Zeichenwerk: volle Warteschlange und Zugriffe auf den Bildspeicher waehrend
    -- des Zeichnens halten den Prozessor an
    d_fb   <= d_io and d_adr(15);
    d_reg  <= d_io and not d_adr(15) and d_adr(14) and not d_adr(13) and not d_adr(12) and not d_adr(11);
    d_wait <= (d_reg and dv_run and d_adr(3) and d_adr(2) and d_adr(0) and not d_adr(1)) or (d_fb and z_busy) or (d_io and d_we and not d_adr(15) and d_adr(14) and d_adr(13) and ((not d_adr(12) and z_full) or (d_adr(12) and z_busy)));
    d_post <= d_io and d_we and not d_wait;
    z_push <= d_post and not d_adr(15) and d_adr(14) and d_adr(13) and not d_adr(12);
    z_cm   <= d_post and not d_adr(15) and d_adr(14) and d_adr(13) and d_adr(12);
    z_cw   <= d_post and d_adr(15);
    g_z    <= z_req and (not last_z or not (d_mem or i_mem)) when st = B_IDLE else '0';
    d_ack <= d_rack or d_ioack or d_post or (m_rvalid and src_d) or (d_mem and d_we and not g_z) when st = B_IDLE else
             d_rack or d_ioack or d_post or (m_rvalid and src_d);
    d_dat <= d_rom when d_rack = '1' else z_q when fb_sel = '1' else io_q when d_ioack = '1' else m_rd;

    U_ROM: boot_rom port map(clk => clk, a_adr => i_adr(11 downto 0), b_adr => d_adr(11 downto 0), a_q => i_rom, b_q => d_rom);
    process(clk) begin
        if rising_edge(clk) then
            i_rack <= i_isrom and not i_rack and not rst;
            d_rack <= d_isrom and not d_rack and not rst;
        end if;
    end process;

    m_req <= '1' when st = B_REQ else '0';
    process(clk) begin
        if rising_edge(clk) then
            case st is
                when B_IDLE =>
                    m_len <= "000"; m_we <= '0'; m_wd <= d_wdat; m_be <= d_sel;
                    src_d <= '0'; src_i <= '0'; src_z <= '0';
                    if g_z = '1' then
                        src_z <= '1'; last_z <= '1'; m_addr <= z_addr; m_len <= "111"; st <= B_REQ;
                    elsif d_mem = '1' then
                        last_z <= '0'; src_d <= '1'; m_we <= d_we; m_addr <= d_adr(23 downto 0);
                        if d_we = '0' and d_cti = "010" then m_len <= "111"; end if;
                        st <= B_REQ;
                    elsif i_mem = '1' then
                        last_z <= '0'; src_i <= '1'; m_addr <= i_adr(23 downto 0);
                        if i_cti = "010" then m_len <= "111"; end if;
                        st <= B_REQ;
                    end if;
                when B_REQ =>
                    if m_ready = '1' then
                        if m_we = '1' then st <= B_WR; else st <= B_RD; end if;
                    end if;
                when B_WR => if m_wnext = '1' then st <= B_IDLE; end if;
                when B_RD => if m_rvalid = '1' and m_rlast = '1' then st <= B_IDLE; end if;
            end case;
            if rst = '1' then st <= B_IDLE; end if;
        end if;
    end process;

    I_RAM: entity work.SDRAM_CTRL
        generic map(CLK_KHZ => CLK_KHZ, CL => 2)
        port map(clk => clk, rst => rst, init_ok => open, req => m_req, we => m_we, addr => m_addr, len => m_len, ready => m_ready,
                 wdata => m_wd, be => m_be, wnext => m_wnext, rdata => m_rd, rvalid => m_rvalid, rlast => m_rlast,
                 RAM_CKE => RAM_CKE, RAM_CSn => RAM_CSn, RAM_RASn => RAM_RASn, RAM_CASn => RAM_CASn, RAM_WEn => RAM_WEn,
                 RAM_BA => RAM_BA, RAM_ADR => RAM_ADR, RAM_DQMn => RAM_DQMn, RAM_DI => RAM_DI, RAM_DO => RAM_DO, RAM_DOE => RAM_DOE);

    -- Register, Bildspeicher, Tastatur, SD-Karte
    process(clk)
        variable wr : boolean;
        variable vs : unsigned(32 downto 0);
        variable ra : integer range 0 to 15;
    begin
        if rising_edge(clk) then
            cyc <= cyc + 1; tick16 <= '0';
            if ms_c = CLK_KHZ - 1 then
                ms_c <= 0; ms <= ms + 1;
                if ms(3 downto 0) = "1111" then tick16 <= '1'; end if;
            else ms_c <= ms_c + 1; end if;
            pg_s <= pg_s(0) & page_act; cd_s <= cd_s(0) & SD_CDn; wp_s <= wp_s(0) & SD_WP;

            d_ioack <= d_io and not d_we and not d_ioack and not d_wait; fb_sel <= d_fb and not d_we and not d_ioack and not d_wait;
            wr := d_post = '1';
            if dv_run = '1' then
                vs := resize(dv_r & dv_l(31), 33) - dv_b;
                if vs(32) = '0' then dv_r <= vs(31 downto 0); dv_l <= dv_l(30 downto 0) & '1';
                else dv_r <= dv_r(30 downto 0) & dv_l(31); dv_l <= dv_l(30 downto 0) & '0'; end if;
                dv_n <= dv_n - 1; if dv_n = 1 then dv_run <= '0'; end if;
            end if;
            ra := to_integer(unsigned(d_adr(3 downto 0)));
            restart <= '0'; u_we <= '0'; t_we <= '0'; a_we <= '0'; p_we <= '0'; sim_we <= '0'; s8 <= '0'; s32 <= '0'; crc_clr <= '0';
            v_a <= d_adr(14 downto 0); v_d <= d_wdat;
            if wr then
                if d_adr(15) = '1' or (d_adr(14) = '1' and d_adr(13) = '1') then null;      -- Zeichenwerk
                elsif d_adr(14) = '0' then t_we <= '1';
                elsif d_adr(12) = '1' then a_we <= '1';
                elsif d_adr(11) = '1' then p_we <= '1';
                else
                    case ra is
                        when 1 => restart <= '1';
                        when 3 => led <= d_wdat(2 downto 0);
                        when 4 => sim_we <= '1'; sim_dat <= d_wdat;
                        when 5 => gfx <= d_wdat(0);
                        when 7 => u_we <= '1';
                        when 8 => s8 <= '1'; s_tx <= d_wdat(7 downto 0);
                        when 9 => s32 <= '1';
                        when 10 => SD_CSn <= d_wdat(0); SD_PWRn <= d_wdat(1); crc_clr <= d_wdat(2); s_half <= d_wdat(15 downto 8);
                        when 11 => a_en <= d_wdat(0); a_gain <= d_wdat(15 downto 8);
                        when 12 => irq <= '0';
                        when 13 => dv_r <= (others => '0'); dv_l <= (others => '1'); dv_b <= unsigned(d_wdat); dv_n <= 32; dv_run <= '1';
                        when 14 => dv_r <= unsigned(d_wdat);
                        when 15 => dv_l <= unsigned(d_wdat);
                        when 2 => dv_b <= unsigned(d_wdat); dv_n <= 32; dv_run <= '1';
                        when others => null;
                    end case;
                end if;
            end if;
            io_q <= (others => '0');
            case ra is
                when 0 => io_q <= std_logic_vector(cyc);
                when 1 => io_q <= std_logic_vector(ms);
                when 2 => io_q <= std_logic_vector(to_unsigned(CLK_KHZ / 100, 16)) & x"000" & "00" & sim_mode;
                when 5 => io_q(2) <= z_busy; io_q(0) <= gfx;
                when 6 =>
                    io_q(7 downto 0) <= fifo(to_integer(fr));
                    if fr /= fw then io_q(8) <= '1'; end if;
                when 7 => io_q(0) <= u_empty and not u_we;
                when 8 | 9 => io_q <= s_rx;
                when 10 => io_q <= s_crc & x"000" & '0' & wp_s(1) & cd_s(1) & (s_busy or s8 or s32);
                when 11 => io_q(9 downto 0) <= a_pos;
                when 13 => io_q <= std_logic_vector(dv_l);
                when others => null;
            end case;
            if ms_c = 0 and ms(1 downto 0) = "00" then irq <= '1'; end if;
            -- beim Lesen von KBD weiterschalten
            if d_io = '1' and d_we = '0' and d_ioack = '0' and d_adr(15 downto 14) = "01" and ra = 6 and fr /= fw then fr <= fr + 1; end if;
            if k_stb = '1' and fw + 1 /= fr then fifo(to_integer(fw)) <= k_byte; fw <= fw + 1; end if;
            if rst = '1' then
                cyc <= (others => '0'); ms <= (others => '0'); ms_c <= 0; led <= "000"; d_ioack <= '0';
                a_en <= '0'; irq <= '0'; dv_run <= '0'; gfx <= '0'; fr <= (others => '0'); fw <= (others => '0');
                SD_CSn <= '0'; SD_PWRn <= '1';             -- Karte aus
            end if;
        end if;
    end process;

    I_KBD: entity work.IKBD
        generic map(BAUD_DIV => CLK_KHZ * 10 / 78125 * 1000 + (CLK_KHZ * 10 mod 78125) * 1000 / 78125, INIT_WAIT_FRAMES => 30, MOUSE => true)
        port map(clk => clk, rst => rst, frame_tick => tick16, rxd => KEYB_RxD, txd => KEYB_TxD,
                 keys => keys, joy0 => open, joy1 => open, mouse_strobe => open, mouse_dx => open, mouse_dy => open, mouse_btn => open,
                 rx_strobe => k_stb, rx_byte => k_byte);

    I_UART: entity work.UART_TX
        generic map(DIV => (CLK_KHZ * 10 + 192) / 384)
        port map(clk => clk, rst => rst, we => u_we, data => v_d(7 downto 0), empty => u_empty, txd => UART_TxD);

    I_SD: entity work.SPI_SD
        port map(clk => clk, rst => rst, start8 => s8, start32 => s32, tx => s_tx, half => s_half, crc_clr => crc_clr,
                 busy => s_busy, rx => s_rx, crc => s_crc, SD_CLK => SD_CLK, SD_MOSI => SD_MOSI, SD_MISO => SD_MISO);

    I_DRAW: entity work.DRAW
        port map(clk => clk, rst => rst, push => z_push, wdata => d_wdat, full => z_full, busy => z_busy, cm_we => z_cm, cm_addr => d_adr(11 downto 0),
                 c_we => z_cw, c_be => d_sel, c_addr => d_adr(13 downto 0), c_q => z_q,
                 m_req => z_req, m_addr => z_addr, m_gnt => g_z, m_rvalid => z_gnt, m_rlast => m_rlast, m_rdata => m_rd,
                 f_we => z_fw, f_addr => z_fa, f_data => z_fd, page => page, page_vis => pg_s(1));
    z_gnt <= m_rvalid and src_z;

    I_SND: entity work.SOUND
        generic map(DIV => (CLK_KHZ * 10 / 49769 * 100 + (CLK_KHZ * 10 mod 49769) * 100 / 49769 + 1) / 3 * 3)
        port map(clk => clk, rst => rst, we => a_we, waddr => v_a(10 downto 0), wdata => v_d, enable => a_en, gain => a_gain, pos => a_pos,
                 smp_l => snd_l, smp_r => snd_r, smp_stb => snd_stb, DAC_SCLK => DAC_SCLK, DAC_SDATA => DAC_SDATA, DAC_SYNCn => DAC_SYNCn, DAC_LDACn => DAC_LDACn);

    I_VID: entity work.VIDEO
        generic map(HDMI_FORMAT => HDMI_FORMAT)
        port map(clk => clk, t_we => t_we, p_we => p_we, f_we => z_fw, faddr => z_fa, fdata => z_fd, waddr => v_a, wdata => v_d, gfx => gfx, page => page, page_act => page_act,
                 pclk => pclk, rst => prst, V_R => V_R, V_G => V_G, V_B => V_B, V_HSYNC => V_HSYNC, V_VSYNC => V_VSYNC);
end architecture;
