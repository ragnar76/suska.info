------------------------------------------------------------------------
-- Bestenliste fuer die Suska-Spiele: fuenf Plaetze mit drei Buchstaben und
-- sechs Ziffern, Eingabe des Namens, Anzeige und Ablage in einer Datei
-- auf der SD-Karte (SD_FILE).
--
-- Ablauf: Nach dem Spielende einen Puls auf check, score liegt dabei als
-- sechs BCD-Ziffern an (Bit 23..20 = erste Stelle). Reicht es fuer die
-- Liste, ist zwei Takte spaeter entry = '1'. Solange das so ist, gehen
-- step (Buchstabe weiter/zurueck) und fire (naechste Stelle) mit dem
-- Puls in_v einmal pro Bild an dieses Modul. Nach der dritten Stelle oder
-- ENTRY_SEC ohne Eingabe wird gespeichert und entry wieder '0'.
--
-- Fehlt die Datei, wird sie beim ersten Eintrag angelegt. Ohne Karte gilt
-- die Liste bis zum Ausschalten.
--
-- Aufbau der Datei (512 Byte Text): 32 Byte Kopfzeile, dann fuenf Zeilen
-- zu 16 Byte "1  AAA  012345" CR LF. Nur diese fuenf werden ersetzt, der
-- Rest bleibt, wie er ist. Stimmt der Aufbau nicht, wird die Datei
-- weder uebernommen noch beschrieben.
--
-- Anzeige: wie TEXT_OVERLAY, pix/box/hl gelten fuer hcnt/vcnt im selben
-- Takt. hl kennzeichnet den neuen Eintrag und die Hinweise. col ist die
-- fertige Schriftfarbe; der Eintrag ATA schillert darin. egg meldet mit
-- einem Takt, dass gerade ATA eingetragen wurde.
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity HISCORE is
    generic(
        FILE_NAME : string(1 to 11);
        TITLE     : string;   -- Spielname fuer die Kopfzeile, hoechstens 12 Zeichen
        ENTRY_SEC : integer range 1 to 120 := 30;
        PWR_WAIT  : integer := 6300000
    );
    port(
        clk      : in  std_logic;
        rst      : in  std_logic;
        hcnt     : in  integer range 0 to 799;
        vcnt     : in  integer range 0 to 524;
        score    : in  std_logic_vector(23 downto 0);
        check    : in  std_logic;
        entry    : out std_logic;
        in_v     : in  std_logic;
        step     : in  integer range -3 to 3;
        fire     : in  std_logic;   -- Flanke
        show     : in  std_logic;
        pix      : out std_logic;
        hl       : out std_logic;
        box      : out std_logic;
        col      : out std_logic_vector(23 downto 0);
        egg      : out std_logic;
        SD_CDn   : in  std_logic;
        SD_WP    : in  std_logic;
        SD_PWRn  : out std_logic;
        SD_CSn   : out std_logic;
        SD_CLK   : out std_logic;
        SD_MOSI  : out std_logic;
        SD_MISO  : in  std_logic
    );
end entity;

architecture rtl of HISCORE is
    subtype code_t is integer range 0 to 37; -- 0 leer, 1..26 A..Z, 27 -, 28..37 Ziffern
    subtype let_t is integer range 0 to 27;
    type name_t is array (0 to 2) of let_t;
    type names_t is array (0 to 4) of name_t;
    type scores_t is array (0 to 4) of std_logic_vector(23 downto 0);
    signal tn     : names_t := (others => (others => 27));
    signal ts     : scores_t := (others => (others => '0'));
    signal last_n : name_t := (others => 1);

    signal ent    : std_logic := '0';
    signal epos   : integer range 0 to 4 := 0;
    signal ecur   : integer range 0 to 2 := 0;
    signal hl_on  : std_logic := '0';
    signal lock   : integer range 0 to 15 := 0;
    signal etmr   : integer range 0 to 7200 := 0;

    -- Datei
    type ram_t is array (0 to 511) of std_logic_vector(7 downto 0);
    signal ram    : ram_t;
    signal ram_q  : std_logic_vector(7 downto 0);
    signal ram_a  : integer range 0 to 511;
    signal status : integer range 0 to 8;
    signal create : std_logic;
    signal rd_we, rd_end, fmt, loaded, save : std_logic := '0';
    signal rd_addr, wr_addr, wa1, la1 : integer range 0 to 511 := 0;
    signal rd_data, wr_data : std_logic_vector(7 downto 0);
    signal ld_pend, ld_run, ld_v : std_logic := '0';
    signal ld_a   : integer range 0 to 511 := 32;

    -- Inhalt einer neuen Datei; die fuenf Listenzeilen setzt P_FILE ein.
    -- Gleicher Text wie in sim/mach_hig.py.
    constant CRLF : string(1 to 2) := character'val(13) & character'val(10);
    constant HEAD : string := TITLE & " (c) by suska.info";
    constant FOOT : string := CRLF & "Suska-IV-B: SD-Karte mit FAT12, FAT16 oder FAT32," & CRLF &
        "Datei ins Hauptverzeichnis. Sie muss 512 Byte gross" & CRLF & "bleiben, bitte nicht bearbeiten." & CRLF;
    function mk_new return ram_t is
        variable t : ram_t := (others => x"20");
    begin
        for i in HEAD'range loop
            t(i - HEAD'low) := std_logic_vector(to_unsigned(character'pos(HEAD(i)), 8));
        end loop;
        for i in FOOT'range loop
            t(112 + i - FOOT'low) := std_logic_vector(to_unsigned(character'pos(FOOT(i)), 8));
        end loop;
        t(30) := x"0D"; t(31) := x"0A"; t(510) := x"0D"; t(511) := x"0A";
        return t;
    end function;
    constant NEWF : ram_t := mk_new;
    signal new_q  : std_logic_vector(7 downto 0);

    function ascii(c : let_t) return std_logic_vector is
    begin
        if c = 0 then return x"20"; elsif c = 27 then return x"2D";
        else return std_logic_vector(to_unsigned(64 + c, 8)); end if;
    end function;
    function letter(b : std_logic_vector(7 downto 0)) return let_t is
        variable v : integer range 0 to 255;
    begin
        v := to_integer(unsigned(b));
        if v >= 65 and v <= 90 then return v - 64; elsif v = 45 then return 27; else return 0; end if;
    end function;
    function nib(s : std_logic_vector(23 downto 0); i : integer range 0 to 5) return std_logic_vector is
        variable v : std_logic_vector(3 downto 0) := "0000";
    begin
        for k in 0 to 5 loop
            if k = i then v := s(23 - 4 * k downto 20 - 4 * k); end if;
        end loop;
        return v;
    end function;

    -- Text
    type str_tab_t is array (0 to 10) of string(1 to 20);
    constant TXT : str_tab_t := (
        "     NO SD CARD     ",
        "    SD CARD BUSY    ",
        "     SD CARD OK     ",
        "  FILE NOT USABLE   ",
        "   SD CARD ERROR    ",
        "  WRITE PROTECTED   ",
        "SD CARD OK  NEW FILE",
        "    SD CARD FULL    ",
        "    NO FAT FORMAT   ",
        "     HIGHSCORES     ",
        "  ENTER YOUR NAME   ");
    type txt_codes_t is array (0 to 10, 0 to 19) of code_t;
    function mk_txt return txt_codes_t is
        variable t : txt_codes_t;
        variable c : character;
    begin
        for m in 0 to 10 loop
            for i in 0 to 19 loop
                c := TXT(m)(i + 1);
                if c = ' ' then t(m, i) := 0; else t(m, i) := character'pos(c) - 64; end if;
            end loop;
        end loop;
        return t;
    end function;
    constant MSG : txt_codes_t := mk_txt;

    type ry_t is array (0 to 7) of integer range 0 to 511;
    constant RY : ry_t := (128, 152, 176, 200, 224, 248, 288, 328); -- Oberkanten der Zeilen
    constant X0 : integer := 160;
    constant LAT : integer := 3;

    type glyph_t is array (0 to 6) of std_logic_vector(4 downto 0);
    type font_t is array (0 to 37) of glyph_t;
    constant FONT : font_t := (
        ("00000","00000","00000","00000","00000","00000","00000"), --  
        ("01110","10001","10001","11111","10001","10001","10001"), -- A
        ("11110","10001","10001","11110","10001","10001","11110"), -- B
        ("01110","10001","10000","10000","10000","10001","01110"), -- C
        ("11110","10001","10001","10001","10001","10001","11110"), -- D
        ("11111","10000","10000","11110","10000","10000","11111"), -- E
        ("11111","10000","10000","11110","10000","10000","10000"), -- F
        ("01110","10001","10000","10111","10001","10001","01111"), -- G
        ("10001","10001","10001","11111","10001","10001","10001"), -- H
        ("01110","00100","00100","00100","00100","00100","01110"), -- I
        ("00111","00010","00010","00010","00010","10010","01100"), -- J
        ("10001","10010","10100","11000","10100","10010","10001"), -- K
        ("10000","10000","10000","10000","10000","10000","11111"), -- L
        ("10001","11011","10101","10101","10001","10001","10001"), -- M
        ("10001","10001","11001","10101","10011","10001","10001"), -- N
        ("01110","10001","10001","10001","10001","10001","01110"), -- O
        ("11110","10001","10001","11110","10000","10000","10000"), -- P
        ("01110","10001","10001","10001","10101","10010","01101"), -- Q
        ("11110","10001","10001","11110","10100","10010","10001"), -- R
        ("01111","10000","10000","01110","00001","00001","11110"), -- S
        ("11111","00100","00100","00100","00100","00100","00100"), -- T
        ("10001","10001","10001","10001","10001","10001","01110"), -- U
        ("10001","10001","10001","10001","10001","01010","00100"), -- V
        ("10001","10001","10001","10101","10101","10101","01010"), -- W
        ("10001","10001","01010","00100","01010","10001","10001"), -- X
        ("10001","10001","01010","00100","00100","00100","00100"), -- Y
        ("11111","00001","00010","00100","01000","10000","11111"), -- Z
        ("00000","00000","00000","11111","00000","00000","00000"), -- -
        ("01110","10001","10011","10101","11001","10001","01110"), -- 0
        ("00100","01100","00100","00100","00100","00100","01110"), -- 1
        ("01110","10001","00001","00010","00100","01000","11111"), -- 2
        ("11111","00010","00100","00010","00001","10001","01110"), -- 3
        ("00010","00110","01010","10010","11111","00010","00010"), -- 4
        ("11111","10000","11110","00001","00001","10001","01110"), -- 5
        ("00110","01000","10000","11110","10001","10001","01110"), -- 6
        ("11111","00001","00010","00100","01000","01000","01000"), -- 7
        ("01110","10001","10001","01110","10001","10001","01110"), -- 8
        ("01110","10001","10001","01111","00001","00010","01100")  -- 9
    );

    signal s1_act, s1_box, s1_cur, s2_act, s2_box, s2_cur, s2_hl : std_logic := '0';
    signal s1_row : integer range 0 to 7 := 0;
    signal s1_col : integer range 0 to 19 := 0;
    signal s1_fx, s1_fy, s2_fx, s2_fy : integer range 0 to 7 := 0;
    signal s2_code : code_t := 0;

    -- schillernder Eintrag
    type pal_t is array (0 to 7) of std_logic_vector(23 downto 0);
    constant PAL : pal_t := (x"FF6060", x"FFA040", x"FFE040", x"80F060", x"40E0D0", x"60A0FF", x"A080FF", x"FF70D0");
    constant ATA : name_t := (1, 20, 1);
    signal fcnt   : unsigned(4 downto 0) := (others => '0');
    signal s1_pal, s2_pal : integer range 0 to 7 := 0;
    signal s2_ata : std_logic := '0';
begin
    I_FILE: entity work.SD_FILE
        generic map(FILE_NAME => FILE_NAME, PWR_WAIT => PWR_WAIT)
        port map(clk => clk, rst => rst, SD_CDn => SD_CDn, SD_WP => SD_WP, SD_PWRn => SD_PWRn, SD_CSn => SD_CSn,
                 SD_CLK => SD_CLK, SD_MOSI => SD_MOSI, SD_MISO => SD_MISO, status => status,
                 rd_we => rd_we, rd_addr => rd_addr, rd_data => rd_data, rd_end => rd_end, fmt_ok => fmt,
                 loaded => loaded, save => save, create => create, wr_addr => wr_addr, wr_data => wr_data);

    entry <= ent;

    ------------------------------------------------------------------
    -- Dateiinhalt: pruefen, zwischenspeichern, beim Schreiben Namen und
    -- Punkte einsetzen
    ------------------------------------------------------------------
    ram_a <= ld_a when ld_run = '1' else wr_addr;

    P_RAM: process(clk)
    begin
        if rising_edge(clk) then
            if rd_we = '1' then ram(rd_addr) <= rd_data; end if;
            ram_q <= ram(ram_a);
            new_q <= NEWF(wr_addr);
        end if;
    end process;

    P_FILE: process(clk)
        variable r, c, v : integer range 0 to 511;
        variable good : boolean;
    begin
        if rising_edge(clk) then
            if rd_we = '1' then
                if rd_addr = 0 then fmt <= '1'; end if;
                if rd_addr >= 32 and rd_addr < 112 then
                    r := (rd_addr - 32) / 16; c := rd_addr mod 16;
                    v := to_integer(unsigned(rd_data));
                    case c is
                        when 0 => good := v = 49 + r;
                        when 3 to 5 => good := v = 32 or v = 45 or (v >= 65 and v <= 90);
                        when 8 to 13 => good := v >= 48 and v <= 57;
                        when 14 => good := v = 13;
                        when 15 => good := v = 10;
                        when others => good := v = 32;
                    end case;
                    if not good then fmt <= '0'; end if;
                end if;
            end if;

            wa1 <= wr_addr;
            if create = '1' then wr_data <= new_q; else wr_data <= ram_q; end if;
            if wa1 >= 32 and wa1 < 112 then
                r := (wa1 - 32) / 16; c := wa1 mod 16;
                wr_data <= x"20";
                if c = 0 then wr_data <= std_logic_vector(to_unsigned(49 + r, 8)); end if;
                if c = 14 then wr_data <= x"0D"; elsif c = 15 then wr_data <= x"0A"; end if;
                if c >= 3 and c <= 5 then wr_data <= ascii(tn(r)(c - 3)); end if;
                if c >= 8 and c <= 13 then wr_data <= x"3" & nib(ts(r), c - 8); end if;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Liste und Eingabe
    ------------------------------------------------------------------
    P_TAB: process(clk)
        variable pos : integer range 0 to 5;
        variable l   : integer range -3 to 31;
        variable r, c : integer range 0 to 511;
        variable fin : boolean;
    begin
        if rising_edge(clk) then
            save <= '0'; ld_v <= '0'; egg <= '0';
            if rst = '1' then
                ent <= '0'; hl_on <= '0'; ld_pend <= '0'; ld_run <= '0'; lock <= 0;
            else
                if loaded = '1' then ld_pend <= '1'; end if;
                if status = 0 then ld_pend <= '0'; end if;

                -- geladene Datei uebernehmen
                if ld_run = '1' then
                    la1 <= ld_a; ld_v <= '1';
                    if ld_a = 111 then ld_run <= '0'; ld_a <= 32; else ld_a <= ld_a + 1; end if;
                elsif ld_pend = '1' and ent = '0' and check = '0' then
                    ld_run <= '1'; ld_pend <= '0'; hl_on <= '0';
                end if;
                if ld_v = '1' then
                    r := (la1 - 32) / 16; c := la1 mod 16;
                    if c >= 3 and c <= 5 then tn(r)(c - 3) <= letter(ram_q); end if;
                    for k in 0 to 5 loop
                        if c = 8 + k then ts(r)(23 - 4 * k downto 20 - 4 * k) <= ram_q(3 downto 0); end if;
                    end loop;
                end if;

                if show = '0' and ent = '0' then hl_on <= '0'; end if;

                if check = '1' and ent = '0' then
                    pos := 5;
                    for i in 4 downto 0 loop
                        if unsigned(score) > unsigned(ts(i)) then pos := i; end if;
                    end loop;
                    if pos < 5 then
                        for i in 4 downto 1 loop
                            if i > pos then tn(i) <= tn(i - 1); ts(i) <= ts(i - 1); end if;
                        end loop;
                        tn(pos) <= last_n; ts(pos) <= score;
                        epos <= pos; ecur <= 0; ent <= '1'; hl_on <= '1'; etmr <= 0; lock <= 15;
                    end if;
                elsif ent = '1' and in_v = '1' then
                    fin := false;
                    if lock /= 0 then lock <= lock - 1; end if;
                    if step /= 0 then
                        l := tn(epos)(ecur) + step;
                        if l < 1 then l := l + 27; elsif l > 27 then l := l - 27; end if;
                        tn(epos)(ecur) <= l;
                    end if;
                    -- Sperre gegen prellende Feuerknoepfe
                    if fire = '1' and lock = 0 then
                        lock <= 12;
                        if ecur = 2 then fin := true; else ecur <= ecur + 1; end if;
                    end if;
                    if step /= 0 or fire = '1' then etmr <= 0;
                    elsif etmr >= ENTRY_SEC * 60 then fin := true;
                    else etmr <= etmr + 1; end if;
                    if fin then
                        ent <= '0';
                        if tn(epos) = ATA then egg <= '1'; end if;
                        -- kam waehrend der Eingabe eine Karte dazu, gilt deren Liste
                        if ld_pend = '0' then save <= '1'; end if;
                    end if;
                end if;
                if ent = '1' then last_n <= tn(epos); end if;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Anzeige: 20 Zeichen breit, Pixel 2x2
    ------------------------------------------------------------------
    P_PIX: process(clk)
        variable x, y, rel : integer range -1024 to 1023;
        variable ru : unsigned(8 downto 0);
        variable dy : unsigned(3 downto 0);
        variable g  : std_logic_vector(4 downto 0);
    begin
        if rising_edge(clk) then
            x := hcnt + LAT; y := vcnt;
            rel := x - X0;
            if hcnt = 0 and vcnt = 0 then fcnt <= fcnt + 1; end if;
            s1_act <= '0'; s1_cur <= '0'; s1_box <= '0'; s1_row <= 0; s1_col <= 0; s1_fx <= 0; s1_fy <= 0;
            if show = '1' and x >= 152 and x < 488 and y >= 116 and y < 354 then s1_box <= '1'; end if;
            if show = '1' and rel >= 0 and rel < 320 then
                ru := to_unsigned(rel, 9);
                s1_col <= to_integer(ru(8 downto 4));
                s1_fx <= to_integer(ru(3 downto 1));
                s1_pal <= to_integer(ru(6 downto 4) - fcnt(4 downto 2));
                for i in 0 to 7 loop
                    if y >= RY(i) and y < RY(i) + 16 then
                        s1_act <= '1'; s1_row <= i;
                        dy := to_unsigned(y - RY(i), 4);
                        s1_fy <= to_integer(dy(3 downto 1));
                        if ent = '1' and i = epos + 1 and to_integer(ru(8 downto 4)) = 6 + ecur and
                           dy(3 downto 1) = 7 then
                            s1_cur <= '1';
                        end if;
                    end if;
                end loop;
            end if;

            s2_act <= s1_act; s2_box <= s1_box; s2_cur <= s1_cur; s2_fx <= s1_fx; s2_fy <= s1_fy;
            s2_code <= 0; s2_hl <= '0'; s2_ata <= '0'; s2_pal <= s1_pal;
            case s1_row is
                when 0 => s2_code <= MSG(9, s1_col); s2_hl <= '1';
                when 6 => if ent = '1' then s2_code <= MSG(10, s1_col); end if; s2_hl <= '1';
                when 7 => s2_code <= MSG(status, s1_col);
                when others =>
                    if hl_on = '1' and s1_row = epos + 1 then s2_hl <= '1'; end if;
                    if tn(s1_row - 1) = ATA then s2_ata <= '1'; end if;
                    case s1_col is
                        when 3 => s2_code <= 28 + s1_row;
                        when 6 to 8 => s2_code <= tn(s1_row - 1)(s1_col - 6);
                        when 11 to 16 => s2_code <= 28 + to_integer(unsigned(nib(ts(s1_row - 1), s1_col - 11)));
                        when others => null;
                    end case;
            end case;

            pix <= '0';
            if s2_act = '1' and s2_fx < 5 then
                if s2_fy = 7 then pix <= s2_cur;
                else
                    g := FONT(s2_code)(s2_fy);
                    pix <= g(4 - s2_fx);
                end if;
            end if;
            hl <= s2_hl; box <= s2_box;
            if s2_ata = '1' then col <= PAL(s2_pal);
            elsif s2_hl = '1' then col <= x"FFD040";
            else col <= x"FFFFFF"; end if;
        end if;
    end process;
end architecture;
