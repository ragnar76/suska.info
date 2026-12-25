------------------------------------------------------------------------
-- Eine 512 Byte grosse Datei im Hauptverzeichnis einer SD-Karte laden
-- und ueberschreiben (SPI-Modus, SDSC, SDHC und SDXC).
--
-- Dateisysteme: FAT12, FAT16, FAT32, mit MBR-Partitionstabelle (erste
-- FAT-Partition) oder ohne Partitionen. Nicht: exFAT, GPT.
--
-- Gibt es die Datei, muss sie genau 512 Byte gross sein. Geschrieben wird
-- dann nur ihr einer Datensektor, und auch das nur, wenn der Inhalt beim
-- Laden vom Benutzer dieses Moduls fuer gut befunden wurde (fmt_ok).
--
-- Fehlt sie, wird sie beim ersten Speichern angelegt (create = '1', solange
-- wr_data ihren Inhalt liefern soll). Reihenfolge: freien Cluster suchen,
-- Daten, FAT, zweite FAT, FSInfo (FAT32), zuletzt der Verzeichniseintrag.
-- Bricht das vorher ab, ist hoechstens ein Cluster belegt, den keiner
-- benutzt. Danach wird die Karte neu gelesen und die Datei gesucht.
-- Ist im Hauptverzeichnis kein Eintrag frei, wird es nicht vergroessert.
--
-- Laden:     rd_we/rd_addr/rd_data liefern die 512 Byte der Datei, danach
--            kommt rd_end. fmt_ok wird 8 Takte spaeter abgefragt, bei '1'
--            folgt loaded (nicht nach einem Fehler beim Schreiben, dann
--            sind die Daten im Spiel neuer als die auf der Karte).
-- Speichern: Puls auf save. wr_addr zaehlt durch die Datei, wr_data muss
--            spaetestens 8 Takte danach stehen.
-- status:    0 keine Karte, 1 beschaeftigt, 2 Datei bereit,
--            3 Datei vorhanden, aber nicht verwendbar, 4 Kartenfehler,
--            5 Karte schreibgeschuetzt (Schieber),
--            6 keine Datei, wird beim Speichern angelegt,
--            7 kein Platz (Karte oder Hauptverzeichnis voll),
--            8 kein lesbares FAT-Dateisystem
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SD_FILE is
    generic(
        FILE_NAME : string(1 to 11) := "SPIEL   HIG"; -- 8+3 ohne Punkt, mit Leerzeichen aufgefuellt
        PWR_WAIT  : integer := 6300000                -- Takte aus und wieder ein (je 0,25 s bei 25 MHz)
    );
    port(
        clk      : in  std_logic;
        rst      : in  std_logic;
        SD_CDn   : in  std_logic;
        SD_WP    : in  std_logic;  -- '1' = Schreibschutz
        SD_PWRn  : out std_logic;
        SD_CSn   : out std_logic;
        SD_CLK   : out std_logic;
        SD_MOSI  : out std_logic;
        SD_MISO  : in  std_logic;
        status   : out integer range 0 to 8;
        rd_we    : out std_logic;
        rd_addr  : out integer range 0 to 511;
        rd_data  : out std_logic_vector(7 downto 0);
        rd_end   : out std_logic;
        fmt_ok   : in  std_logic;
        loaded   : out std_logic;
        save     : in  std_logic;
        create   : out std_logic;
        wr_addr  : out integer range 0 to 511;
        wr_data  : in  std_logic_vector(7 downto 0)
    );
end entity;

architecture rtl of SD_FILE is
    subtype byte_t is std_logic_vector(7 downto 0);

    -- Byte-Schieber
    signal b_go, b_busy : std_logic := '0';
    signal b_tx, b_rx, b_sh : byte_t := x"FF";
    signal b_bit  : integer range 0 to 7 := 0;
    signal b_div  : integer range 0 to 31 := 0;
    signal b_ph   : std_logic := '0';
    signal slow   : std_logic := '1';
    signal miso_s : std_logic_vector(1 downto 0) := "11";

    signal cd_s   : std_logic_vector(1 downto 0) := "11";
    signal cd_cnt : integer range 0 to 1023 := 0;
    signal card   : std_logic := '0';
    signal wp_s   : std_logic_vector(1 downto 0) := "11";

    type st_t is (S_NOCARD, S_OFF, S_ON, S_DUMMY, S_CMD, S_RESP, S_EXT, S_DISP,
                  S_RTOK, S_RDATA, S_RCRC, S_PARSE, S_CALC1, S_CALC2, S_CALC3, S_CLUS, S_CLUS2,
                  S_DIRNEXT, S_FMT, S_READY, S_WTOK, S_WDATA, S_WCRC, S_WRESP, S_WBUSY,
                  S_NOFILE, S_ERR, S_FAIL,
                  S_GEO1, S_GEO2, S_GEO3, S_NOTFOUND, S_NEW, S_FULL, S_NOFS, S_FREENEXT, S_RMW, S_WNEXT);
    signal st     : st_t := S_NOCARD;
    type cmd_t is (C_0, C_8, C_55, C_41, C_58, C_16, C_17, C_24);
    signal cmd    : cmd_t := C_0;
    type kind_t is (K_MBR, K_BPB, K_FAT, K_DIR, K_FILE, K_FREE, K_RMW);
    signal kind   : kind_t := K_MBR;
    signal cnt    : integer range 0 to 1023 := 0;
    signal tmr    : integer range 0 to 33554431 := 0;
    signal tries  : integer range 0 to 15 := 0;
    signal retry  : integer range 0 to 3 := 0;
    signal r1     : byte_t := x"FF";
    signal ext    : std_logic_vector(31 downto 0) := (others => '0');
    signal v2, hc : std_logic := '0';
    signal pend   : std_logic := '0';
    signal frame  : std_logic_vector(47 downto 0) := (others => '1');

    -- Dateisystem
    signal lba, vol, fat_lba, data_lba, f_lba : unsigned(31 downto 0) := (others => '0');
    signal fsz32, clus, x_sh, p_start : unsigned(31 downto 0) := (others => '0');
    signal fsz16, resv, rootent, bps, d_size_lo : unsigned(15 downto 0) := (others => '0');
    signal spc, x_s, nfat, b0 : unsigned(7 downto 0) := (others => '0');
    signal p_ok, p_hit, sig_ok, is32 : std_logic := '0';
    signal dir_left : unsigned(15 downto 0) := (others => '0');
    signal chain    : integer range 0 to 255 := 0;
    signal d_match, d_sz, found, d_end : std_logic := '0';
    signal d_clus   : unsigned(31 downto 0) := (others => '0');

    -- Anlegen
    type wstep_t is (W_FILE, W_DATA, W_FAT1, W_FAT2, W_FSI, W_DIR);
    signal wstep    : wstep_t := W_FILE;
    signal made     : std_logic := '0';   -- schon einmal angelegt, kein zweites Mal
    signal exists, slot_ok, is12, nomirror : std_logic := '0';
    signal root_lba, slot_lba, tot, maxcl : unsigned(31 downto 0) := (others => '0');
    signal tot16, fsi : unsigned(15 downto 0) := (others => '0');
    signal slot_i   : unsigned(3 downto 0) := (others => '0');
    signal ncl, nc, fs_i, n_sec : unsigned(31 downto 0) := (others => '0');
    signal n_pos    : integer range 0 to 511 := 0;
    signal n_odd    : std_logic := '0';
    signal ph3      : integer range 0 to 2 := 0;
    signal ent      : std_logic_vector(23 downto 0) := (others => '0');
    signal fsi_ok, fsi_nz, fsi_nff, borrow : std_logic := '0';
    type buf_t is array (0 to 511) of byte_t;
    signal sbuf     : buf_t;
    signal buf_we   : std_logic := '0';
    signal buf_wa, buf_ra : integer range 0 to 511 := 0;
    signal buf_d, buf_q, w_byte : byte_t := x"00";

    function ch(c : character) return byte_t is
    begin
        return std_logic_vector(to_unsigned(character'pos(c), 8));
    end function;
    function pow2(v : unsigned(7 downto 0)) return boolean is
    begin
        return v /= 0 and (v and (v - 1)) = 0;
    end function;
begin
    ------------------------------------------------------------------
    -- Ein Byte senden und zugleich empfangen, SPI-Modus 0. Gelesen wird am
    -- Ende der High-Phase. 25,17 MHz / 64 = 393 kHz oder / 8 = 3,1 MHz.
    ------------------------------------------------------------------
    P_BYTE: process(clk)
    begin
        if rising_edge(clk) then
            miso_s <= miso_s(0) & SD_MISO;
            if rst = '1' or card = '0' then
                b_busy <= '0'; b_ph <= '0';
            elsif b_busy = '0' then
                b_ph <= '0';
                if b_go = '1' then
                    b_busy <= '1'; b_sh <= b_tx; b_bit <= 7; b_div <= 0;
                end if;
            elsif (slow = '1' and b_div = 31) or (slow = '0' and b_div = 3) then
                b_div <= 0;
                b_ph <= not b_ph;
                if b_ph = '1' then
                    b_sh <= b_sh(6 downto 0) & miso_s(1);
                    if b_bit = 0 then
                        b_busy <= '0';
                        b_rx <= b_sh(6 downto 0) & miso_s(1);
                    else
                        b_bit <= b_bit - 1;
                    end if;
                end if;
            else
                b_div <= b_div + 1;
            end if;
        end if;
    end process;

    P_CD: process(clk)
    begin
        if rising_edge(clk) then
            cd_s <= cd_s(0) & SD_CDn;
            wp_s <= wp_s(0) & SD_WP;
            if cd_s(1) = not card then
                cd_cnt <= 0;
            elsif cd_cnt = 1023 then
                card <= not cd_s(1); cd_cnt <= 0;
            else
                cd_cnt <= cd_cnt + 1;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Sektorpuffer: FAT, FSInfo und Verzeichnis werden gelesen und mit den
    -- hier eingesetzten Bytes zurueckgeschrieben
    ------------------------------------------------------------------
    buf_ra <= cnt when cnt < 512 else 0;

    P_BUF: process(clk)
        variable e : integer range 0 to 31;
    begin
        if rising_edge(clk) then
            if buf_we = '1' then sbuf(buf_wa) <= buf_d; end if;
            buf_q <= sbuf(buf_ra);

            w_byte <= buf_q;
            e := buf_ra mod 32;
            case wstep is
                when W_FILE | W_DATA => w_byte <= wr_data;
                when W_FAT1 | W_FAT2 =>  -- Ende der Kette eintragen
                    if is32 = '1' then
                        if buf_ra = n_pos then w_byte <= buf_q(7 downto 4) & x"F";
                        elsif buf_ra + 3 >= n_pos and buf_ra < n_pos then w_byte <= x"FF"; end if;
                    elsif is12 = '1' and n_odd = '0' then
                        if buf_ra + 1 = n_pos then w_byte <= x"FF";
                        elsif buf_ra = n_pos then w_byte <= buf_q(7 downto 4) & x"F"; end if;
                    elsif is12 = '1' then
                        if buf_ra + 1 = n_pos then w_byte <= x"F" & buf_q(3 downto 0);
                        elsif buf_ra = n_pos then w_byte <= x"FF"; end if;
                    elsif buf_ra + 1 = n_pos or buf_ra = n_pos then w_byte <= x"FF"; end if;
                when W_FSI =>            -- ein freier Cluster weniger
                    if buf_ra >= 488 and buf_ra < 492 and borrow = '1' then
                        w_byte <= std_logic_vector(unsigned(buf_q) - 1);
                    end if;
                when W_DIR =>
                    if buf_ra / 32 = to_integer(slot_i) then
                        w_byte <= x"00";
                        if e <= 10 then w_byte <= ch(FILE_NAME(e + 1)); end if;
                        case e is
                            when 11 => w_byte <= x"20";
                            when 16 | 18 | 24 => w_byte <= x"21";  -- 1.1.2026, es gibt keine Uhr
                            when 17 | 19 | 25 => w_byte <= x"5C";
                            when 20 => w_byte <= std_logic_vector(nc(23 downto 16));
                            when 21 => w_byte <= std_logic_vector(nc(31 downto 24));
                            when 26 => w_byte <= std_logic_vector(nc(7 downto 0));
                            when 27 => w_byte <= std_logic_vector(nc(15 downto 8));
                            when 29 => w_byte <= x"02";
                            when others => null;
                        end case;
                    end if;
            end case;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Ablauf
    ------------------------------------------------------------------
    P_MAIN: process(clk)
        variable slot : boolean;   -- Byte-Schieber frei, b_rx gilt
        variable i, e : integer range 0 to 511;
        variable b    : byte_t;
        variable done, zero : boolean;

        procedure send(v : byte_t) is
        begin
            b_tx <= v; b_go <= '1';
        end procedure;

        procedure command(c : cmd_t; n : integer; arg : unsigned(31 downto 0); crc : byte_t) is
        begin
            cmd <= c; cnt <= 0; st <= S_CMD;
            frame <= "01" & std_logic_vector(to_unsigned(n, 6)) & std_logic_vector(arg) & crc;
        end procedure;

        function sd_adr(l : unsigned(31 downto 0); h : std_logic) return unsigned is
        begin
            if h = '1' then return l; else return l(22 downto 0) & "000000000"; end if;
        end function;

        procedure read_sector(l : unsigned(31 downto 0); k : kind_t) is
        begin
            kind <= k; lba <= l;
            command(C_17, 17, sd_adr(l, hc), x"FF");
        end procedure;

        procedure write_sector(l : unsigned(31 downto 0); w : wstep_t) is
        begin
            wstep <= w; lba <= l;
            command(C_24, 24, sd_adr(l, hc), x"FF");
        end procedure;

        -- lesen, dann mit den Aenderungen fuer w zurueckschreiben
        procedure rmw(l : unsigned(31 downto 0); w : wstep_t) is
        begin
            wstep <= w;
            read_sector(l, K_RMW);
        end procedure;
    begin
        if rising_edge(clk) then
            b_go <= '0'; buf_we <= '0';
            rd_we <= '0'; rd_end <= '0'; loaded <= '0';
            slot := b_go = '0' and b_busy = '0';
            b := b_rx;

            if rst = '1' or card = '0' then
                st <= S_NOCARD; pend <= '0'; retry <= 0; made <= '0'; wstep <= W_FILE; tmr <= 0;
                SD_PWRn <= '1'; SD_CSn <= '0'; slow <= '1'; b_tx <= x"00";
            else
                if save = '1' and (st = S_READY or st = S_NEW or st = S_WTOK or st = S_WDATA or st = S_WCRC or
                                   st = S_WRESP or st = S_WBUSY) then
                    pend <= '1';
                end if;

                case st is
                    when S_NOCARD =>
                        st <= S_OFF; tmr <= 0;

                    -- Karte stromlos, alle Leitungen auf 0
                    when S_OFF =>
                        SD_PWRn <= '1'; SD_CSn <= '0'; slow <= '1'; b_tx <= x"00";
                        if tmr = PWR_WAIT then tmr <= 0; st <= S_ON; else tmr <= tmr + 1; end if;
                    when S_ON =>
                        SD_PWRn <= '0'; SD_CSn <= '1'; b_tx <= x"FF";
                        if tmr = PWR_WAIT then
                            tmr <= 0; cnt <= 0; tries <= 0; st <= S_DUMMY;
                        else tmr <= tmr + 1; end if;
                    when S_DUMMY =>
                        if slot then
                            if cnt = 12 then command(C_0, 0, x"00000000", x"95");
                            else send(x"FF"); cnt <= cnt + 1; end if;
                        end if;

                    ------------------ Kommando ------------------
                    when S_CMD =>
                        if slot then
                            cnt <= cnt + 1;
                            case cnt is
                                when 0 => SD_CSn <= '1'; send(x"FF");
                                when 1 => SD_CSn <= '0'; send(x"FF");
                                when 2 to 7 =>
                                    send(frame(47 downto 40));
                                    frame <= frame(39 downto 0) & x"FF";
                                when others => send(x"FF"); cnt <= 0; st <= S_RESP;
                            end case;
                        end if;
                    when S_RESP =>
                        if slot then
                            r1 <= b;
                            if b(7) = '0' then
                                cnt <= 0;
                                if (cmd = C_8 and b(2) = '0') or cmd = C_58 then
                                    send(x"FF"); st <= S_EXT;
                                else
                                    st <= S_DISP;
                                end if;
                            elsif cnt = 20 then st <= S_DISP;
                            else send(x"FF"); cnt <= cnt + 1; end if;
                        end if;
                    when S_EXT =>
                        if slot then
                            ext <= ext(23 downto 0) & b;
                            if cnt = 3 then st <= S_DISP;
                            else send(x"FF"); cnt <= cnt + 1; end if;
                        end if;

                    when S_DISP =>
                        case cmd is
                            when C_0 =>
                                if r1 = x"01" then
                                    command(C_8, 8, x"000001AA", x"87");
                                elsif tries = 15 then st <= S_ERR;
                                else tries <= tries + 1; command(C_0, 0, x"00000000", x"95"); end if;
                            when C_8 =>
                                if r1(7) = '1' then st <= S_ERR;
                                else
                                    v2 <= not r1(2);
                                    tmr <= 0;
                                    if r1(2) = '0' and ext(11 downto 0) /= x"1AA" then st <= S_ERR;
                                    else command(C_55, 55, x"00000000", x"65"); end if;
                                end if;
                            when C_55 =>
                                if r1(7 downto 1) /= "0000000" then st <= S_ERR;
                                elsif v2 = '1' then command(C_41, 41, x"40000000", x"77");
                                else command(C_41, 41, x"00000000", x"E5"); end if;
                            when C_41 =>
                                if r1 = x"00" then command(C_58, 58, x"00000000", x"FD");
                                elsif r1 /= x"01" or tmr = 4095 then st <= S_ERR; -- gut 1,5 s
                                else tmr <= tmr + 1; command(C_55, 55, x"00000000", x"65"); end if;
                            when C_58 =>
                                if r1 /= x"00" then st <= S_ERR;
                                else
                                    hc <= ext(30) and v2;
                                    command(C_16, 16, x"00000200", x"15");
                                end if;
                            when C_16 =>
                                if r1 /= x"00" then st <= S_ERR;
                                else slow <= '0'; read_sector(x"00000000", K_MBR); end if;
                            when C_17 =>
                                if r1 /= x"00" then st <= S_ERR;
                                else tmr <= 0; send(x"FF"); st <= S_RTOK; end if;
                            when C_24 =>
                                if r1 /= x"00" then st <= S_ERR;
                                else cnt <= 0; send(x"FF"); st <= S_WTOK; end if;
                        end case;

                    ------------------ Sektor lesen ------------------
                    when S_RTOK =>
                        if slot then
                            if b = x"FE" then
                                cnt <= 0; send(x"FF"); st <= S_RDATA;
                                p_ok <= '0'; p_hit <= '0'; sig_ok <= '0'; found <= '0'; d_end <= '0';
                                d_match <= '0'; d_sz <= '0'; fsi_ok <= '1'; fsi_nz <= '0'; fsi_nff <= '0';
                            elsif b /= x"FF" or tmr = 200000 then st <= S_ERR; -- ueber 0,5 s
                            else tmr <= tmr + 1; send(x"FF"); end if;
                        end if;
                    when S_RDATA =>
                        if slot then
                            send(x"FF");
                            i := cnt; e := cnt mod 32;
                            if cnt = 511 then cnt <= 0; st <= S_RCRC; else cnt <= cnt + 1; end if;

                            if kind = K_FILE then
                                rd_we <= '1'; rd_addr <= i; rd_data <= b;
                            end if;

                            if kind = K_RMW then
                                buf_we <= '1'; buf_wa <= i; buf_d <= b;
                                -- FSInfo: Kennungen und Zahl der freien Cluster pruefen
                                case i is
                                    when 0 | 1 => if b /= x"52" then fsi_ok <= '0'; end if;
                                    when 2   => if b /= x"61" then fsi_ok <= '0'; end if;
                                    when 3   => if b /= x"41" then fsi_ok <= '0'; end if;
                                    when 484 | 485 => if b /= x"72" then fsi_ok <= '0'; end if;
                                    when 486 => if b /= x"41" then fsi_ok <= '0'; end if;
                                    when 487 => if b /= x"61" then fsi_ok <= '0'; end if;
                                    when 488 to 491 =>
                                        if b /= x"00" then fsi_nz <= '1'; end if;
                                        if b /= x"FF" then fsi_nff <= '1'; end if;
                                    when others => null;
                                end case;
                            end if;

                            -- freien Cluster suchen; ncl ist der Eintrag, der gerade endet
                            if kind = K_FREE then
                                ent <= b & ent(23 downto 8);
                                done := false; zero := false;
                                if is32 = '1' then
                                    done := i mod 4 = 3;
                                    zero := b(3 downto 0) = "0000" and ent = x"000000";
                                elsif is12 = '1' then
                                    if ph3 = 2 then ph3 <= 0; else ph3 <= ph3 + 1; end if;
                                    -- Eintraege ueber eine Sektorgrenze (i = 0) werden ausgelassen
                                    if ph3 = 1 then
                                        done := true;
                                        zero := i /= 0 and ent(23 downto 16) = x"00" and b(3 downto 0) = "0000";
                                    elsif ph3 = 2 then
                                        done := true;
                                        zero := i /= 0 and ent(23 downto 20) = "0000" and b = x"00";
                                    end if;
                                else
                                    done := i mod 2 = 1;
                                    zero := b = x"00" and ent(23 downto 16) = x"00";
                                end if;
                                if done then
                                    ncl <= ncl + 1;
                                    if zero and found = '0' and ncl >= 2 and ncl <= maxcl then
                                        found <= '1'; nc <= ncl; n_pos <= i; n_sec <= fs_i;
                                        if ph3 = 2 then n_odd <= '1'; else n_odd <= '0'; end if;
                                    end if;
                                end if;
                            end if;

                            if kind = K_MBR or kind = K_BPB then
                                case i is
                                    when 0  => b0 <= unsigned(b);
                                    when 11 => bps(7 downto 0) <= unsigned(b);
                                    when 12 => bps(15 downto 8) <= unsigned(b);
                                    when 13 => spc <= unsigned(b);
                                    when 14 => resv(7 downto 0) <= unsigned(b);
                                    when 15 => resv(15 downto 8) <= unsigned(b);
                                    when 16 => nfat <= unsigned(b);
                                    when 17 => rootent(7 downto 0) <= unsigned(b);
                                    when 18 => rootent(15 downto 8) <= unsigned(b);
                                    when 19 => tot16(7 downto 0) <= unsigned(b);
                                    when 20 => tot16(15 downto 8) <= unsigned(b);
                                    when 22 => fsz16(7 downto 0) <= unsigned(b);
                                    when 23 => fsz16(15 downto 8) <= unsigned(b);
                                    when 36 to 39 => fsz32 <= unsigned(b) & fsz32(31 downto 8);
                                    when 32 to 35 => tot <= unsigned(b) & tot(31 downto 8);
                                    when 40 => nomirror <= b(7);
                                    when 48 => fsi(7 downto 0) <= unsigned(b);
                                    when 49 => fsi(15 downto 8) <= unsigned(b);
                                    when 44 to 47 => clus <= unsigned(b) & clus(31 downto 8);
                                    when 510 => if b = x"55" then sig_ok <= '1'; end if;
                                    when 511 => if b /= x"AA" then sig_ok <= '0'; end if;
                                    when others => null;
                                end case;
                                -- Partitionstabelle: erste FAT-Partition
                                if i >= 446 and i < 510 then
                                    case (i - 446) mod 16 is
                                        when 4 =>
                                            p_hit <= '0';
                                            if p_ok = '0' and (b = x"01" or b = x"04" or b = x"06" or
                                                               b = x"0B" or b = x"0C" or b = x"0E") then
                                                p_hit <= '1'; p_ok <= '1';
                                            end if;
                                        when 8 to 11 =>
                                            if p_hit = '1' then p_start <= unsigned(b) & p_start(31 downto 8); end if;
                                        when others => null;
                                    end case;
                                end if;
                            end if;

                            if kind = K_FAT and i / 4 = to_integer(clus(6 downto 0)) then
                                p_start <= unsigned(b) & p_start(31 downto 8);
                            end if;

                            if kind = K_DIR and found = '0' and d_end = '0' then
                                if e = 0 then
                                    d_match <= '1'; d_sz <= '1';
                                    if b = x"00" then d_end <= '1'; end if;
                                    -- erster freier Eintrag
                                    if (b = x"00" or b = x"E5") and slot_ok = '0' then
                                        slot_ok <= '1'; slot_lba <= lba;
                                        slot_i <= to_unsigned(i / 32, 4);
                                    end if;
                                end if;
                                if e <= 10 then
                                    if b /= ch(FILE_NAME(e + 1)) then d_match <= '0'; end if;
                                end if;
                                case e is
                                    -- kein Verzeichnis, kein Datentraegername, nicht schreibgeschuetzt
                                    when 11 =>
                                        if d_match = '1' and b(3) = '0' then exists <= '1'; end if;
                                        if (b and x"19") /= x"00" then d_match <= '0'; end if;
                                    when 20 => d_clus(23 downto 16) <= unsigned(b);
                                    when 21 => d_clus(31 downto 24) <= unsigned(b);
                                    when 26 => d_clus(7 downto 0) <= unsigned(b);
                                    when 27 => d_clus(15 downto 8) <= unsigned(b);
                                    when 28 | 30 => if b /= x"00" then d_sz <= '0'; end if;
                                    when 29 => if b /= x"02" then d_sz <= '0'; end if;
                                    when 31 => if b = x"00" and d_sz = '1' and d_match = '1' then found <= '1'; end if;
                                    when others => null;
                                end case;
                            end if;
                        end if;
                    when S_RCRC =>
                        if slot then
                            if cnt = 1 then
                                SD_CSn <= '1'; st <= S_PARSE;
                            else cnt <= 1; send(x"FF"); end if;
                        end if;

                    ------------------ Dateisystem ------------------
                    when S_PARSE =>
                        case kind is
                            when K_MBR | K_BPB =>
                                if sig_ok = '0' then st <= S_NOFS;
                                elsif (b0 = x"EB" or b0 = x"E9") and bps = 512 and pow2(spc) and
                                      (nfat = 1 or nfat = 2) and resv /= 0 then
                                    if kind = K_MBR then vol <= (others => '0'); end if;
                                    st <= S_CALC1;
                                elsif kind = K_MBR and p_ok = '1' then
                                    vol <= p_start;
                                    read_sector(p_start, K_BPB);
                                else st <= S_NOFS; end if;
                            when K_FAT =>
                                if p_start(27 downto 0) >= x"FFFFFF8" then st <= S_NOTFOUND;
                                elsif p_start(27 downto 0) < 2 or p_start(27 downto 0) = x"FFFFFF7" or chain = 255 then
                                    st <= S_NOFS;
                                else
                                    clus <= "0000" & p_start(27 downto 0);
                                    chain <= chain + 1;
                                    dir_left <= resize(spc, 16);
                                    st <= S_CLUS;
                                end if;
                            when K_DIR =>
                                if found = '1' then
                                    clus <= d_clus;
                                    if is32 = '0' then clus(31 downto 16) <= (others => '0'); end if;
                                    st <= S_CLUS;
                                elsif d_end = '1' then st <= S_NOTFOUND;
                                else dir_left <= dir_left - 1; st <= S_DIRNEXT; end if;
                            when K_FILE =>
                                rd_end <= '1'; cnt <= 0; st <= S_FMT;
                            when K_FREE =>
                                if found = '1' then
                                    -- Datensektor des neuen Clusters
                                    clus <= nc; st <= S_CLUS;
                                elsif ncl > maxcl or fs_i + 1 >= fsz32 then st <= S_FULL;
                                else fs_i <= fs_i + 1; st <= S_FREENEXT; end if;
                            when K_RMW =>
                                if wstep = W_FSI and (fsi_ok = '0' or fsi_nz = '0' or fsi_nff = '0') then
                                    rmw(slot_lba, W_DIR);  -- FSInfo ohne brauchbare Zahl bleibt, wie es ist
                                else st <= S_RMW; end if;
                        end case;

                    when S_CALC1 =>
                        fat_lba <= vol + resv;
                        if fsz16 /= 0 then is32 <= '0'; fsz32 <= resize(fsz16, 32); else is32 <= '1'; end if;
                        st <= S_CALC2;
                    when S_CALC2 =>
                        if nfat = 2 then data_lba <= fat_lba + (fsz32(30 downto 0) & '0');
                        else data_lba <= fat_lba + fsz32; end if;
                        st <= S_CALC3;
                    when S_CALC3 =>
                        chain <= 0; found <= '0'; exists <= '0'; slot_ok <= '0';
                        root_lba <= data_lba;
                        if tot16 /= 0 then tot <= resize(tot16, 32); end if;
                        if is32 = '0' then
                            data_lba <= data_lba + rootent(15 downto 4);
                            nomirror <= '0';
                        end if;
                        st <= S_GEO1;
                    -- Zahl der Cluster, daraus FAT12 oder FAT16
                    when S_GEO1 =>
                        x_sh <= tot - (data_lba - vol); x_s <= spc;
                        st <= S_GEO2;
                    when S_GEO2 =>
                        if x_s = 1 then
                            maxcl <= x_sh + 1;
                            if x_sh < 4085 and is32 = '0' then is12 <= '1'; else is12 <= '0'; end if;
                            st <= S_GEO3;
                        else
                            x_sh <= '0' & x_sh(31 downto 1);
                            x_s <= '0' & x_s(7 downto 1);
                        end if;
                    when S_GEO3 =>
                        if is32 = '1' then
                            dir_left <= resize(spc, 16);
                            st <= S_CLUS;
                        elsif rootent < 16 then st <= S_NOFS;
                        else
                            dir_left <= resize(rootent(15 downto 4), 16);
                            read_sector(root_lba, K_DIR);
                        end if;

                    -- Cluster in Sektor umrechnen: (clus - 2) * spc + data_lba
                    when S_CLUS =>
                        x_sh <= clus - 2; x_s <= spc;
                        if clus < 2 then st <= S_NOFS; else st <= S_CLUS2; end if;
                    when S_CLUS2 =>
                        if x_s = 1 then
                            if kind = K_FREE then
                                write_sector(x_sh + data_lba, W_DATA);
                            elsif found = '1' then
                                f_lba <= x_sh + data_lba;
                                read_sector(x_sh + data_lba, K_FILE);
                            else
                                read_sector(x_sh + data_lba, K_DIR);
                            end if;
                        else
                            x_sh <= x_sh(30 downto 0) & '0';
                            x_s <= '0' & x_s(7 downto 1);
                        end if;
                    when S_DIRNEXT =>
                        if dir_left /= 0 then read_sector(lba + 1, K_DIR);
                        elsif is32 = '1' then read_sector(fat_lba + clus(27 downto 7), K_FAT);
                        else st <= S_NOTFOUND; end if;

                    ------------------ Datei fehlt: anlegen ------------------
                    when S_NOTFOUND =>
                        if exists = '1' then st <= S_NOFILE;
                        elsif made = '1' then st <= S_FAIL;
                        elsif slot_ok = '0' or nomirror = '1' then st <= S_FULL;
                        else st <= S_NEW; end if;
                    when S_NEW =>
                        if pend = '1' and wp_s(1) = '1' then pend <= '0';
                        elsif pend = '1' then
                            -- pend bleibt gesetzt, bis die Datei gefunden und beschrieben ist
                            ncl <= (others => '0'); fs_i <= (others => '0'); ph3 <= 0;
                            st <= S_FREENEXT;
                        end if;
                    when S_FREENEXT =>
                        read_sector(fat_lba + fs_i, K_FREE);
                    when S_RMW =>
                        write_sector(lba, wstep);
                    when S_WNEXT =>
                        case wstep is
                            when W_DATA => rmw(fat_lba + n_sec, W_FAT1);
                            when W_FAT1 | W_FAT2 =>
                                if wstep = W_FAT1 and nfat = 2 then rmw(fat_lba + fsz32 + n_sec, W_FAT2);
                                elsif is32 = '1' and fsi /= 0 and fsi < resv then rmw(vol + fsi, W_FSI);
                                else rmw(slot_lba, W_DIR); end if;
                            when W_FSI => rmw(slot_lba, W_DIR);
                            when W_DIR =>
                                made <= '1'; wstep <= W_FILE;
                                read_sector(x"00000000", K_MBR);
                            when W_FILE => retry <= 0; made <= '0'; st <= S_READY;
                        end case;

                    ------------------ Datei geladen ------------------
                    when S_FMT =>
                        if cnt = 8 then
                            if fmt_ok = '1' then
                                loaded <= not pend;
                                if pend = '0' then retry <= 0; end if;
                                st <= S_READY;
                            else st <= S_NOFILE; end if;
                        else cnt <= cnt + 1; end if;
                    when S_READY =>
                        if pend = '1' and wp_s(1) = '1' then
                            pend <= '0';
                        elsif pend = '1' then
                            write_sector(f_lba, W_FILE);
                            if save = '0' then pend <= '0'; end if;
                        end if;

                    ------------------ Sektor schreiben ------------------
                    when S_WTOK =>
                        if slot then send(x"FE"); cnt <= 0; borrow <= '1'; st <= S_WDATA; end if;
                    when S_WDATA =>
                        if slot then
                            send(w_byte);
                            if cnt >= 488 and buf_q /= x"00" then borrow <= '0'; end if;
                            if cnt = 511 then cnt <= 0; st <= S_WCRC; else cnt <= cnt + 1; end if;
                        end if;
                    when S_WCRC =>
                        if slot then
                            send(x"FF");
                            if cnt = 2 then st <= S_WRESP; else cnt <= cnt + 1; end if;
                        end if;
                    when S_WRESP =>
                        if slot then
                            tmr <= 0;
                            if b(4 downto 0) = "00101" then send(x"FF"); st <= S_WBUSY;
                            else pend <= '1'; st <= S_ERR; end if;
                        end if;
                    when S_WBUSY =>
                        if slot then
                            if b = x"FF" then SD_CSn <= '1'; st <= S_WNEXT;
                            elsif tmr = 400000 then pend <= '1'; st <= S_ERR; -- ueber 1 s
                            else tmr <= tmr + 1; send(x"FF"); end if;
                        end if;

                    when S_NOFILE | S_FULL | S_NOFS =>
                        SD_CSn <= '1'; pend <= '0';
                    -- Fehler: dreimal mit frisch eingeschalteter Karte versuchen
                    when S_ERR =>
                        tmr <= 0;
                        if cmd = C_24 then pend <= '1'; end if;
                        wstep <= W_FILE;
                        if retry = 3 then st <= S_FAIL; else retry <= retry + 1; st <= S_OFF; end if;
                    when S_FAIL =>
                        SD_CSn <= '1'; pend <= '0';
                end case;
            end if;
        end if;
    end process;

    SD_CLK  <= b_ph;
    SD_MOSI <= b_sh(7) when b_busy = '1' else b_tx(7);
    wr_addr <= cnt when cnt < 512 else 0;

    create <= '1' when wstep = W_DATA else '0';

    status <= 0 when card = '0' else
              5 when (st = S_READY or st = S_NEW) and wp_s(1) = '1' else
              2 when st = S_READY else
              3 when st = S_NOFILE else
              4 when st = S_FAIL else
              6 when st = S_NEW else
              7 when st = S_FULL else
              8 when st = S_NOFS else 1;
end architecture;
