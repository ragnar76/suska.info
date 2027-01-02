------------------------------------------------------------------------
-- SDRAM-Controller fuer den AS4C16M32SC auf der Suska-IV-B
-- (16 M x 32 Bit: 4 Baenke, 8192 Zeilen, 512 Spalten, 64 MB).
--
-- Wortadresse addr = Zeile(23..11) Bank(10..9) Spalte(8..0).
-- Ein Auftrag umfasst 1 bis 8 Worte (len = Anzahl - 1). Die unteren drei
-- Adressbits laufen dabei im Kreis, ein Achterblock bleibt also in seiner
-- Cachezeile und kann mit dem gewuenschten Wort beginnen.
--
-- Auftrag : angenommen an der Taktflanke, an der req = '1' und ready = '1'.
-- Schreiben: wdata/be muessen ab der Annahme das erste Wort zeigen. Jeder
--            Takt mit wnext = '1' verbraucht ein Wort.
-- Lesen   : rvalid = '1' liefert je Takt ein Wort in rdata, rlast das letzte.
--
-- Geoeffnete Zeilen bleiben offen (eine je Bank). Auffrischen laeuft
-- selbsttaetig. Das SDRAM arbeitet mit Burstlaenge 1, jedes Wort bekommt
-- seinen eigenen Befehl.
--
-- RAM_CLK kommt aus der PLL und laeuft clk um einige ns voraus. Die Daten
-- zu einem Lesebefehl werden CL + 1 Takte nach dem Befehl uebernommen.
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SDRAM_CTRL is
    generic(
        CLK_KHZ  : integer := 86000;
        CL       : integer range 2 to 3 := 2;
        INIT_US  : integer := 200             -- Pause nach dem Einschalten
    );
    port(
        clk, rst : in  std_logic;
        init_ok  : out std_logic;

        req      : in  std_logic;
        we       : in  std_logic;
        addr     : in  std_logic_vector(23 downto 0);
        len      : in  std_logic_vector(2 downto 0);
        ready    : out std_logic;
        wdata    : in  std_logic_vector(31 downto 0);
        be       : in  std_logic_vector(3 downto 0);
        wnext    : out std_logic;
        rdata    : out std_logic_vector(31 downto 0);
        rvalid   : out std_logic;
        rlast    : out std_logic;

        RAM_CKE  : out std_logic;
        RAM_CSn  : out std_logic;
        RAM_RASn : out std_logic;
        RAM_CASn : out std_logic;
        RAM_WEn  : out std_logic;
        RAM_BA   : out std_logic_vector(1 downto 0);
        RAM_ADR  : out std_logic_vector(12 downto 0);
        RAM_DQMn : out std_logic_vector(3 downto 0);  -- heisst im Schaltplan so, '1' sperrt
        RAM_DI   : in  std_logic_vector(31 downto 0);     -- Datenpins getrennt, der
        RAM_DO   : out std_logic_vector(31 downto 0);     -- Tristate-Treiber sitzt im Top-Level
        RAM_DOE  : out std_logic_vector(31 downto 0)
    );
end entity;

architecture rtl of SDRAM_CTRL is
    -- Nanosekunden in Takte, aufgerundet
    function clks(ns : integer) return integer is
    begin
        return (ns * (CLK_KHZ / 100) + 9999) / 10000;
    end function;
    constant C_RCD : integer := clks(20);
    constant C_RP  : integer := clks(20);
    constant C_RAS : integer := clks(44);
    constant C_RFC : integer := clks(66);
    constant C_WR  : integer := 2;
    constant C_REF : integer := CLK_KHZ * 75 / 10000;      -- 7,5 us (hoechstens 7,8)
    constant C_INI : integer := CLK_KHZ / 100 * INIT_US / 10 + 1;

    -- Befehle: RASn CASn WEn
    subtype cmd_t is std_logic_vector(2 downto 0);
    constant NOP : cmd_t := "111";
    constant ACT : cmd_t := "011";
    constant RD  : cmd_t := "101";
    constant WR  : cmd_t := "100";
    constant PRE : cmd_t := "010";
    constant REF : cmd_t := "001";
    constant MRS : cmd_t := "000";

    type st_t is (S_PAUSE, S_IPRE, S_IREF, S_IMRS, S_IDLE, S_PRE, S_ACT, S_RW, S_RPRE, S_REF);
    signal st     : st_t := S_PAUSE;
    signal w      : integer range 0 to C_INI := 0;         -- Wartetakte
    signal n_ref  : integer range 0 to 8 := 0;
    signal ref_c  : integer range 0 to C_REF := 0;
    signal ref_rq : std_logic := '0';
    signal ras_c  : integer range 0 to 7 := 0;             -- Takte bis PRE nach ACT erlaubt ist
    signal wr_c   : integer range 0 to 3 := 0;             -- dasselbe nach einem Schreibbefehl

    type rows_t is array (0 to 3) of std_logic_vector(12 downto 0);
    signal row    : rows_t := (others => (others => '0'));
    signal open_b : std_logic_vector(3 downto 0) := "0000";

    signal a_we   : std_logic := '0';
    signal a_row  : std_logic_vector(12 downto 0) := (others => '0');
    signal a_ba   : std_logic_vector(1 downto 0) := "00";
    signal a_col  : std_logic_vector(8 downto 0) := (others => '0');
    signal a_n    : unsigned(2 downto 0) := "000";

    signal cmd    : cmd_t := NOP;
    signal dq_o   : std_logic_vector(31 downto 0) := (others => '0');
    signal dq_oe  : std_logic_vector(31 downto 0) := (others => '0'); -- je Pin ein Register
    signal dq_i   : std_logic_vector(31 downto 0) := (others => '0');
    signal rp, rl : std_logic_vector(0 to CL + 1) := (others => '0');
    signal rd_busy, ready_i : std_logic;
begin
    RAM_CKE  <= '1';
    RAM_CSn  <= '0';
    RAM_RASn <= cmd(2); RAM_CASn <= cmd(1); RAM_WEn <= cmd(0);
    RAM_DO <= dq_o; RAM_DOE <= dq_oe;

    rdata   <= dq_i;
    rvalid  <= rp(CL + 1);
    rlast   <= rl(CL + 1);
    rd_busy <= '1' when rp(0 to CL + 1) /= (0 to CL + 1 => '0') else '0';
    -- vor dem Schreiben muss der Datenbus frei sein
    ready_i <= '1' when st = S_IDLE and w = 0 and ref_rq = '0' and not (we = '1' and rd_busy = '1') else '0';
    ready   <= ready_i;
    wnext   <= '1' when st = S_RW and w = 0 and a_we = '1' else '0';

    process(clk)
        variable b : integer range 0 to 3;
    begin
        if rising_edge(clk) then
            cmd <= NOP; dq_oe <= (others => '0');
            RAM_DQMn <= "0000";
            dq_i <= RAM_DI;
            rp <= '0' & rp(0 to CL); rl <= '0' & rl(0 to CL);

            if ras_c /= 0 then ras_c <= ras_c - 1; end if;
            if wr_c  /= 0 then wr_c  <= wr_c - 1; end if;
            if ref_c = C_REF then ref_c <= 0; ref_rq <= '1'; else ref_c <= ref_c + 1; end if;

            if w /= 0 then
                w <= w - 1;
                if init_ok = '0' then RAM_DQMn <= "1111"; end if; -- waehrend der Einschaltfolge
            else
                case st is
                    when S_PAUSE =>
                        RAM_DQMn <= "1111";
                        w <= C_INI - 1; st <= S_IPRE;
                    when S_IPRE =>
                        cmd <= PRE; RAM_ADR <= (10 => '1', others => '0');
                        w <= C_RP - 1; n_ref <= 8; st <= S_IREF;
                    when S_IREF =>
                        cmd <= REF; w <= C_RFC - 1;
                        if n_ref = 1 then st <= S_IMRS; end if;
                        n_ref <= n_ref - 1;
                    when S_IMRS =>
                        cmd <= MRS; RAM_BA <= "00";
                        RAM_ADR <= (others => '0');
                        RAM_ADR(6 downto 4) <= std_logic_vector(to_unsigned(CL, 3)); -- Burst 1, sequentiell
                        w <= 2; ref_rq <= '0'; ref_c <= 0; st <= S_IDLE;
                        init_ok <= '1';

                    when S_IDLE =>
                        if ref_rq = '1' then
                            st <= S_RPRE;
                        elsif req = '1' and ready_i = '1' then
                            a_we  <= we;
                            a_row <= addr(23 downto 11);
                            a_ba  <= addr(10 downto 9);
                            a_col <= addr(8 downto 0);
                            a_n   <= unsigned(len);
                            b := to_integer(unsigned(addr(10 downto 9)));
                            if open_b(b) = '0' then st <= S_ACT;
                            elsif row(b) = addr(23 downto 11) then st <= S_RW;
                            else st <= S_PRE; end if;
                        end if;

                    when S_PRE =>
                        if ras_c = 0 and wr_c = 0 then
                            cmd <= PRE; RAM_BA <= a_ba; RAM_ADR(10) <= '0';
                            w <= C_RP - 1; st <= S_ACT;
                        end if;
                    when S_ACT =>
                        b := to_integer(unsigned(a_ba));
                        cmd <= ACT; RAM_BA <= a_ba; RAM_ADR <= a_row;
                        row(b) <= a_row; open_b(b) <= '1';
                        ras_c <= C_RAS - 1; w <= C_RCD - 1; st <= S_RW;
                    when S_RW =>
                        RAM_BA <= a_ba; RAM_ADR <= "0000" & a_col;
                        a_col(2 downto 0) <= std_logic_vector(unsigned(a_col(2 downto 0)) + 1);
                        if a_we = '1' then
                            cmd <= WR; dq_o <= wdata; dq_oe <= (others => '1'); RAM_DQMn <= not be;
                            wr_c <= C_WR - 1;
                        else
                            cmd <= RD; rp(0) <= '1';
                            if a_n = 0 then rl(0) <= '1'; end if;
                        end if;
                        a_n <= a_n - 1;
                        if a_n = 0 then st <= S_IDLE; end if;

                    when S_RPRE =>
                        if ras_c = 0 and wr_c = 0 then
                            cmd <= PRE; RAM_ADR(10) <= '1'; open_b <= "0000";
                            w <= C_RP - 1; st <= S_REF;
                        end if;
                    when S_REF =>
                        cmd <= REF; ref_rq <= '0';
                        w <= C_RFC - 1; st <= S_IDLE;
                end case;
            end if;

            if rst = '1' then
                st <= S_PAUSE; w <= 0; open_b <= "0000"; ref_rq <= '0'; init_ok <= '0';
                cmd <= NOP; dq_oe <= (others => '0'); rp <= (others => '0'); rl <= (others => '0');
                ras_c <= 0; wr_c <= 0;
            end if;
        end if;
    end process;
end architecture;
