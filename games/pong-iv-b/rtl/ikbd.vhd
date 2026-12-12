------------------------------------------------------------------------
-- IKBD-Anbindung fuer eigene Suska-IV-B-Cores
--
-- Der AVR der Suska spricht auf KEYB_RxD/KEYB_TxD das Protokoll des
-- Atari-IKBD (HD6301): 7812,5 Baud, 8N1. Dieses Modul
--   * empfaengt Bytes und zerlegt sie in Tasten- und Joystick-Ereignisse,
--   * ueberspringt Maus-, Status- und Uhrzeit-Pakete,
--   * schickt nach dem Start: 0x80 0x01 (Reset), dann 0x12 (Maus aus,
--     damit Joystick 0 frei ist) und 0x14 (Joystick-Ereignisse melden).
--
-- Tasten (Atari-Scancodes): W 0x11, S 0x1F, Cursor hoch 0x48,
-- Cursor runter 0x50, Leertaste 0x39. Loslassen = Scancode + 0x80.
-- Joystick-Byte: Bit 0 hoch, 1 runter, 2 links, 3 rechts, 7 Feuer.
------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity IKBD is
    generic(
        BAUD_DIV         : integer := 3222; -- 25,171 MHz / 7812,5 Baud
        INIT_WAIT_FRAMES : integer range 1 to 63 := 30 -- Wartezeit vor/zwischen Kommandos
    );
    port(
        clk        : in  std_logic;
        rst        : in  std_logic;
        frame_tick : in  std_logic; -- einmal pro Bild
        rxd        : in  std_logic;
        txd        : out std_logic;

        key_w      : out std_logic;
        key_s      : out std_logic;
        key_up     : out std_logic;
        key_down   : out std_logic;
        key_space  : out std_logic;
        joy0       : out std_logic_vector(7 downto 0);
        joy1       : out std_logic_vector(7 downto 0);

        rx_strobe  : out std_logic; -- ein Takt pro empfangenem Byte
        rx_byte    : out std_logic_vector(7 downto 0)
    );
end entity IKBD;

architecture rtl of IKBD is
    -- Empfaenger
    signal rx_s      : std_logic_vector(2 downto 0) := "111";
    type rx_state_t is (RX_IDLE, RX_START, RX_DATA, RX_STOP);
    signal rx_state  : rx_state_t := RX_IDLE;
    signal rx_cnt    : integer range 0 to BAUD_DIV - 1 := 0;
    signal rx_bit    : integer range 0 to 7 := 0;
    signal rx_sh     : std_logic_vector(7 downto 0) := (others => '0');
    signal rx_valid  : std_logic := '0';
    signal rx_last   : std_logic_vector(7 downto 0) := (others => '0');

    -- Paket-Parser
    type pend_t is (P_NONE, P_SKIP, P_JOY0, P_JOY1, P_FD0, P_FD1);
    signal pend      : pend_t := P_NONE;
    signal skip_cnt  : integer range 0 to 7 := 0;
    signal k_w, k_s, k_up, k_down, k_space : std_logic := '0';
    signal j0, j1    : std_logic_vector(7 downto 0) := (others => '0');

    -- Sender
    type cmd_rom_t is array(0 to 3) of std_logic_vector(7 downto 0);
    constant CMDS    : cmd_rom_t := (x"80", x"01", x"12", x"14");
    signal tx_sh     : std_logic_vector(9 downto 0) := (others => '1');
    signal tx_bits   : integer range 0 to 10 := 0;
    signal tx_cnt    : integer range 0 to BAUD_DIV - 1 := 0;
    signal tx_idx    : integer range 0 to 4 := 0;
    signal tx_wait   : integer range 0 to 63 := 0;
begin

    ------------------------------------------------------------------
    -- UART-Empfaenger, 8N1, LSB zuerst, Abtastung in Bitmitte
    ------------------------------------------------------------------
    P_RX: process(clk)
    begin
        if rising_edge(clk) then
            rx_s <= rx_s(1 downto 0) & rxd;
            rx_valid <= '0';
            if rst = '1' then
                rx_state <= RX_IDLE;
            else
                case rx_state is
                    when RX_IDLE =>
                        if rx_s(2) = '0' then
                            rx_cnt   <= BAUD_DIV / 2;
                            rx_state <= RX_START;
                        end if;
                    when RX_START =>
                        if rx_cnt = 0 then
                            if rx_s(2) = '0' then
                                rx_cnt   <= BAUD_DIV - 1;
                                rx_bit   <= 0;
                                rx_state <= RX_DATA;
                            else
                                rx_state <= RX_IDLE;
                            end if;
                        else
                            rx_cnt <= rx_cnt - 1;
                        end if;
                    when RX_DATA =>
                        if rx_cnt = 0 then
                            rx_sh  <= rx_s(2) & rx_sh(7 downto 1);
                            rx_cnt <= BAUD_DIV - 1;
                            if rx_bit = 7 then
                                rx_state <= RX_STOP;
                            else
                                rx_bit <= rx_bit + 1;
                            end if;
                        else
                            rx_cnt <= rx_cnt - 1;
                        end if;
                    when RX_STOP =>
                        if rx_cnt = 0 then
                            if rx_s(2) = '1' then
                                rx_last  <= rx_sh;
                                rx_valid <= '1';
                            end if;
                            rx_state <= RX_IDLE;
                        else
                            rx_cnt <= rx_cnt - 1;
                        end if;
                end case;
            end if;
        end if;
    end process P_RX;

    rx_strobe <= rx_valid;
    rx_byte   <= rx_last;

    ------------------------------------------------------------------
    -- Parser
    ------------------------------------------------------------------
    P_PARSE: process(clk)
        variable b    : std_logic_vector(7 downto 0);
        variable make : std_logic;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                pend <= P_NONE; skip_cnt <= 0;
                k_w <= '0'; k_s <= '0'; k_up <= '0'; k_down <= '0'; k_space <= '0';
                j0 <= (others => '0'); j1 <= (others => '0');
            elsif rx_valid = '1' then
                b := rx_last;
                case pend is
                    when P_SKIP =>
                        if skip_cnt <= 1 then pend <= P_NONE; end if;
                        if skip_cnt /= 0 then skip_cnt <= skip_cnt - 1; end if;
                    when P_JOY0 => j0 <= b; pend <= P_NONE;
                    when P_JOY1 => j1 <= b; pend <= P_NONE;
                    when P_FD0  => j0 <= b; pend <= P_FD1;
                    when P_FD1  => j1 <= b; pend <= P_NONE;
                    when P_NONE =>
                        case b is
                            when x"F6"                         => pend <= P_SKIP; skip_cnt <= 7; -- Status
                            when x"F7"                         => pend <= P_SKIP; skip_cnt <= 5; -- Maus absolut
                            when x"F8" | x"F9" | x"FA" | x"FB" => pend <= P_SKIP; skip_cnt <= 2; -- Maus relativ
                            when x"FC"                         => pend <= P_SKIP; skip_cnt <= 6; -- Uhrzeit
                            when x"FD"                         => pend <= P_FD0;                 -- Joystick-Bericht
                            when x"FE"                         => pend <= P_JOY0;                -- Joystick 0
                            when x"FF"                         => pend <= P_JOY1;                -- Joystick 1
                            when x"F0" | x"F1" | x"F2" | x"F3" | x"F4" | x"F5" => null;       -- z. B. 0xF1 nach Reset
                            when others =>
                                make := not b(7);
                                case b(6 downto 0) is
                                    when "0010001" => k_w     <= make; -- 0x11
                                    when "0011111" => k_s     <= make; -- 0x1F
                                    when "1001000" => k_up    <= make; -- 0x48
                                    when "1010000" => k_down  <= make; -- 0x50
                                    when "0111001" => k_space <= make; -- 0x39
                                    when others    => null;
                                end case;
                        end case;
                end case;
            end if;
        end if;
    end process P_PARSE;

    key_w <= k_w; key_s <= k_s; key_up <= k_up; key_down <= k_down; key_space <= k_space;
    joy0 <= j0; joy1 <= j1;

    ------------------------------------------------------------------
    -- Sender: warten, 0x80 0x01, warten, 0x12 0x14
    ------------------------------------------------------------------
    P_TX: process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                tx_sh <= (others => '1'); tx_bits <= 0; tx_cnt <= 0;
                tx_idx <= 0; tx_wait <= 0;
            elsif tx_bits /= 0 then
                if tx_cnt = 0 then
                    tx_sh   <= '1' & tx_sh(9 downto 1);
                    tx_bits <= tx_bits - 1;
                    tx_cnt  <= BAUD_DIV - 1;
                else
                    tx_cnt <= tx_cnt - 1;
                end if;
            elsif tx_idx < 4 then
                if (tx_idx = 0 or tx_idx = 2) and tx_wait < INIT_WAIT_FRAMES then
                    -- vor 0x80 und vor 0x12 warten (IKBD-Selbsttest nach Reset)
                    if frame_tick = '1' then
                        tx_wait <= tx_wait + 1;
                    end if;
                else
                    tx_sh   <= '1' & CMDS(tx_idx) & '0'; -- Stopp, Daten, Start
                    tx_bits <= 10;
                    tx_cnt  <= BAUD_DIV - 1;
                    tx_idx  <= tx_idx + 1;
                    tx_wait <= 0;
                end if;
            end if;
        end if;
    end process P_TX;

    txd <= tx_sh(0);

end architecture rtl;
