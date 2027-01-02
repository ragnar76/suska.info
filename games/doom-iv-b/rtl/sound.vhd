------------------------------------------------------------------------
-- Ton fuer den Doom-Core:
--   * FM-Synthesizer mit 18 Stimmen zu je zwei Operatoren, Parameter und
--     Huellkurven nach Art der OPL-Bausteine (dafuer sind die
--     Instrumente in den WAD-Dateien beschrieben)
--   * Ringspeicher mit 1024 Abtastwerten (rechts(31..16) links(15..0)),
--     den der Prozessor mit 11025 Hz fuellt, linear interpoliert
--   * Ausgabe ueber den AD5302 (2 x 8 Bit) mit dreifacher Abtastrate und
--     Rueckfuehrung des Rundungsfehlers
-- Ein Durchgang dauert DIV Takte, das muss etwa 49769 Hz ergeben
-- (86 MHz / 1728 = 49769 Hz).
--
-- Schreibadressen (Worte):
--   0x000..0x3FF Ringspeicher
--   0x400..0x423 Operator A: 3..0 RR, 7..4 SL, 11..8 DR, 15..12 AR,
--                19..16 MULT, 20 KSR, 21 EGT, 22 VIB, 23 AM, 25..24 Welle
--   0x440..0x463 Operator B: 8..0 Daempfung in 0,1875 dB
--   0x480..0x491 Stimme: 9..0 FNUM, 12..10 Oktave, 13 Taste, 16..14
--                Rueckkopplung, 17 Addition, 18 links, 19 rechts,
--                20 wechselt bei jedem neuen Anschlag
-- Operator = Stimme * 2 (Modulator) bzw. + 1 (Traeger).
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.fm_pkg.all;

entity SOUND is
    generic(DIV : integer := 1296);                           -- Takte je Abtastwert, durch 3 teilbar, mindestens 1200
    port(
        clk, rst : in  std_logic;
        we       : in  std_logic;
        waddr    : in  std_logic_vector(10 downto 0);
        wdata    : in  std_logic_vector(31 downto 0);
        enable   : in  std_logic;
        gain     : in  std_logic_vector(7 downto 0);          -- Musik
        pos      : out std_logic_vector(9 downto 0);          -- Leseposition im Ring
        smp_l, smp_r : out std_logic_vector(15 downto 0);     -- fuer die Simulation
        smp_stb  : out std_logic;
        DAC_SCLK, DAC_SDATA, DAC_SYNCn, DAC_LDACn : out std_logic
    );
end entity;

architecture rtl of SOUND is
    type ring_t is array (0 to 1023) of std_logic_vector(31 downto 0);
    type opa_t  is array (0 to 63) of std_logic_vector(25 downto 0);
    type opb_t  is array (0 to 63) of std_logic_vector(8 downto 0);
    type chn_t  is array (0 to 31) of std_logic_vector(20 downto 0);
    type sta_t  is array (0 to 63) of std_logic_vector(30 downto 0);
    type fbk_t  is array (0 to 31) of std_logic_vector(25 downto 0);
    signal ring : ring_t := (others => (others => '0'));
    signal opa  : opa_t := (others => (others => '0'));
    signal opb  : opb_t := (others => (others => '1'));
    signal chn  : chn_t := (others => (others => '0'));
    signal sta  : sta_t := (others => (30 => '0', 29 downto 28 => '1', 27 downto 19 => '1', others => '0'));
    signal fbk  : fbk_t := (others => (others => '0'));
    signal ring_q : std_logic_vector(31 downto 0) := (others => '0');
    signal qa : std_logic_vector(25 downto 0) := (others => '0');
    signal qb : std_logic_vector(8 downto 0) := (others => '0');
    signal qc : std_logic_vector(20 downto 0) := (others => '0');
    signal qs, ws : std_logic_vector(30 downto 0) := (others => '0');
    signal qf, wf : std_logic_vector(25 downto 0) := (others => '0');
    signal s_we, f_we : std_logic := '0';

    signal cnt  : integer range 0 to DIV - 1 := 0;
    signal op   : unsigned(5 downto 0) := (others => '0');
    signal stp  : integer range 0 to 15 := 0;
    signal run  : std_logic := '0';
    -- langsame Schwingungen und Huellkurventakt
    signal eg   : unsigned(14 downto 0) := (others => '0');
    signal trd  : integer range 0 to 63 := 0;
    signal trp  : integer range 0 to 209 := 0;
    signal trem : unsigned(4 downto 0) := (others => '0');
    signal vibc : unsigned(12 downto 0) := (others => '0');

    signal ph   : unsigned(18 downto 0) := (others => '0');
    signal env  : unsigned(8 downto 0) := (others => '1');
    signal st   : unsigned(1 downto 0) := "11";              -- 0 Anschlag, 1 Abfall, 2 Halten, 3 Ausklang
    signal tg   : std_logic := '0';
    signal inc0 : unsigned(17 downto 0) := (others => '0');
    signal inc  : unsigned(21 downto 0) := (others => '0');
    signal r4   : unsigned(3 downto 0) := (others => '0');
    signal rof  : unsigned(3 downto 0) := (others => '0');
    signal rate : unsigned(6 downto 0) := (others => '0');
    signal einc : unsigned(3 downto 0) := (others => '0');
    signal tot  : unsigned(8 downto 0) := (others => '1');
    signal pa   : unsigned(9 downto 0) := (others => '0');
    signal sgn, mute : std_logic := '0';
    signal la, xa : unsigned(7 downto 0) := (others => '0');
    signal lq   : unsigned(11 downto 0) := (others => '0');
    signal xq   : unsigned(9 downto 0) := (others => '0');
    signal att  : unsigned(12 downto 0) := (others => '0');
    signal mag  : unsigned(11 downto 0) := (others => '0');
    signal o    : signed(12 downto 0) := (others => '0');
    signal o_mod : signed(12 downto 0) := (others => '0');
    signal al, ar : signed(18 downto 0) := (others => '0');
    signal ml, mr : signed(27 downto 0) := (others => '0');

    signal rpos : unsigned(9 downto 0) := (others => '0');
    signal frac : unsigned(15 downto 0) := (others => '0');
    signal ra   : unsigned(9 downto 0) := (others => '0');
    signal r0, r1 : std_logic_vector(31 downto 0) := (others => '0');
    signal dl, dr : signed(16 downto 0) := (others => '0');
    signal pl, pr : signed(25 downto 0) := (others => '0');
    signal sl, sr : signed(15 downto 0) := (others => '0');
    signal hl, hr : signed(27 downto 0) := (others => '0');  -- Gleichanteil * 1024

    signal el, er : signed(8 downto 0) := (others => '0');
    signal word   : std_logic_vector(31 downto 0) := (others => '0');
    signal dc     : integer range 0 to DIV / 3 - 1 := 0;

    function sat16(x : signed) return signed is
    begin
        if x > 32767 then return to_signed(32767, 16); elsif x < -32768 then return to_signed(-32768, 16); end if;
        return resize(x, 16);
    end function;
begin
    pos <= std_logic_vector(rpos); smp_l <= std_logic_vector(sl); smp_r <= std_logic_vector(sr);

    -- Speicher, je ein Schreib- und ein Leseanschluss
    process(clk) begin if rising_edge(clk) then
        if we = '1' and waddr(10) = '0' then ring(to_integer(unsigned(waddr(9 downto 0)))) <= wdata; end if;
        ring_q <= ring(to_integer(ra)); end if; end process;
    process(clk) begin if rising_edge(clk) then
        if we = '1' and waddr(10) = '1' and waddr(7 downto 6) = "00" then opa(to_integer(unsigned(waddr(5 downto 0)))) <= wdata(25 downto 0); end if;
        qa <= opa(to_integer(op)); end if; end process;
    process(clk) begin if rising_edge(clk) then
        if we = '1' and waddr(10) = '1' and waddr(7 downto 6) = "01" then opb(to_integer(unsigned(waddr(5 downto 0)))) <= wdata(8 downto 0); end if;
        qb <= opb(to_integer(op)); end if; end process;
    process(clk) begin if rising_edge(clk) then
        if we = '1' and waddr(10) = '1' and waddr(7 downto 6) = "10" then chn(to_integer(unsigned(waddr(4 downto 0)))) <= wdata(20 downto 0); end if;
        qc <= chn(to_integer(op(5 downto 1))); end if; end process;
    process(clk) begin if rising_edge(clk) then
        if s_we = '1' then sta(to_integer(op)) <= ws; end if;
        qs <= sta(to_integer(op)); end if; end process;
    process(clk) begin if rising_edge(clk) then
        if f_we = '1' then fbk(to_integer(op(5 downto 1))) <= wf; end if;
        qf <= fbk(to_integer(op(5 downto 1))); end if; end process;
    process(clk) begin if rising_edge(clk) then
        lq <= to_unsigned(LOGSIN(to_integer(la)), 12); xq <= to_unsigned(EXPT(to_integer(xa)), 10); end if; end process;

    process(clk)
        variable fn  : unsigned(9 downto 0);
        variable fv  : unsigned(10 downto 0);
        variable d   : unsigned(2 downto 0);
        variable s   : unsigned(1 downto 0);
        variable mu  : unsigned(3 downto 0);
        variable rh  : integer range 0 to 15;
        variable k   : unsigned(14 downto 0);
        variable z   : unsigned(14 downto 0);
        variable p   : std_logic;
        variable ev : unsigned(8 downto 0);
        variable e10 : unsigned(10 downto 0);
        variable am  : signed(13 downto 0);
        variable m   : signed(13 downto 0);
        variable fbn : integer range 0 to 7;
        variable v   : signed(16 downto 0);
    begin
        if rising_edge(clk) then
            s_we <= '0'; f_we <= '0'; smp_stb <= '0';
            if cnt = DIV - 1 then
                cnt <= 0; run <= '1'; op <= (others => '0'); stp <= 0; al <= (others => '0'); ar <= (others => '0');
                eg <= eg + 1; vibc <= vibc + 1;
                if trd = 63 then
                    trd <= 0;
                    if trp = 209 then trp <= 0; else trp <= trp + 1; end if;
                else trd <= trd + 1; end if;
                if trp < 105 then trem <= to_unsigned(trp / 4, 5); else trem <= to_unsigned((209 - trp) / 4, 5); end if;
                if resize(frac, 17) + 14518 > 65535 then rpos <= rpos + 1; end if;      -- 11025 / 49769 * 65536
                frac <= frac + 14518;
            else cnt <= cnt + 1; end if;

            if run = '1' then
                if stp = 15 then
                    stp <= 0; op <= op + 1;
                    if op = 35 then run <= '0'; end if;
                else stp <= stp + 1; end if;
                case stp is
                    when 1 =>
                        fn := unsigned(qc(9 downto 0)); fv := '0' & fn;
                        if qa(22) = '1' then                                -- Vibrato, 7 Cent
                            d := '0' & fn(9 downto 8);
                            if vibc(11 downto 10) /= 2 then d := '0' & d(2 downto 1); end if;
                            if vibc(11 downto 10) = 0 then d := "000"; end if;
                            if vibc(12) = '0' then fv := fv + d; else fv := fv - d; end if;
                        end if;
                        inc0 <= shift_right(shift_left(resize(fv, 18), to_integer(unsigned(qc(12 downto 10)))), 1);
                        ph <= unsigned(qs(18 downto 0)); env <= unsigned(qs(27 downto 19)); tg <= qc(20);
                        s := unsigned(qs(29 downto 28));
                        if qc(13) = '0' then s := "11";
                        elsif qs(30) /= qc(20) then s := "00"; ph <= (others => '0'); end if;
                        st <= s;
                        case s is
                            when "00" => r4 <= unsigned(qa(15 downto 12));
                            when "01" => r4 <= unsigned(qa(11 downto 8));
                            when "10" => if qa(21) = '1' then r4 <= "0000"; else r4 <= unsigned(qa(3 downto 0)); end if;
                            when others => r4 <= unsigned(qa(3 downto 0));
                        end case;
                        if qa(20) = '1' then rof <= unsigned(qc(12 downto 10)) & fn(9); else rof <= "00" & unsigned(qc(12 downto 11)); end if;
                    when 2 =>
                        mu := unsigned(qa(19 downto 16));
                        case to_integer(mu) is when 11 => mu := x"A"; when 13 => mu := x"C"; when 14 => mu := x"F"; when others => null; end case;
                        if mu = 0 then inc <= resize(inc0(17 downto 1), 22); else inc <= inc0 * mu; end if;
                        rate <= ('0' & r4 & "00") + rof;
                        if r4 = 0 then rate <= (others => '0'); elsif ('0' & r4 & "00") + rof > 63 then rate <= to_unsigned(63, 7); end if;
                    when 3 =>
                        rh := to_integer(rate(5 downto 2)); einc <= "0000";
                        if rh < 12 then k := shift_right(eg, 12 - rh); z := shift_left(k, 12 - rh); else k := eg; z := eg; end if;
                        case rate(1 downto 0) is                            -- Zusatzschritte fuer die Viertelstufen
                            when "00" => p := '0';
                            when "01" => if k(1 downto 0) = 3 then p := '1'; else p := '0'; end if;
                            when "10" => p := k(0);
                            when others => if k(1 downto 0) = 0 then p := '0'; else p := '1'; end if;
                        end case;
                        if rate(5 downto 2) = 0 then null;
                        elsif rh = 15 then einc <= "1000";
                        elsif rh >= 12 then if p = '1' then einc <= shift_left("0010", rh - 12); else einc <= shift_left("0001", rh - 12); end if;
                        elsif z = eg then
                            -- acht Schritte, davon 4 bis 7 wirksam
                            if k(0) = '1' or (rate(1 downto 0) = "01" and k(2 downto 0) = 4) or (rate(1 downto 0) = "10" and k(1 downto 0) = 2)
                               or (rate(1 downto 0) = "11" and k(2 downto 0) /= 0) then einc <= "0001"; end if;
                        end if;
                    when 4 =>
                        ph <= ph + inc(18 downto 0);
                        -- env * einc / 8, einc ist immer 0, 1, 2, 4 oder 8
                        if einc(3) = '1' then ev := env; elsif einc(2) = '1' then ev := shift_right(env, 1); elsif einc(1) = '1' then ev := shift_right(env, 2); else ev := shift_right(env, 3); end if;
                        if st = 0 then
                            if rate >= 60 then env <= (others => '0'); st <= "01";
                            elsif env = 0 then st <= "01";
                            else
                                m := resize(signed('0' & env), 14) - signed(resize(ev, 14)) - 1;   -- exponentiell ansteigend
                                if einc /= 0 then
                                    if m < 0 then env <= (others => '0'); else env <= unsigned(m(8 downto 0)); end if;
                                end if;
                            end if;
                        else
                            e10 := ("00" & env) + einc;
                            if e10 > 511 then env <= (others => '1'); else env <= e10(8 downto 0); end if;
                            if st = 1 and (env(8 downto 4) >= resize(unsigned(qa(7 downto 4)), 5)) and not (qa(7 downto 4) = "1111" and env(8 downto 4) /= 31) then st <= "10"; end if;
                        end if;
                    when 5 =>
                        e10 := ("00" & env) + unsigned(qb);
                        if qa(23) = '1' then e10 := e10 + trem(4 downto 2); end if;
                        if e10 > 511 then tot <= (others => '1'); else tot <= e10(8 downto 0); end if;
                        am := resize(signed(qf(12 downto 0)), 14) + signed(qf(25 downto 13));
                        fbn := to_integer(unsigned(qc(16 downto 14)));
                        if op(0) = '0' then
                            if fbn = 0 then m := (others => '0'); else m := shift_right(am, 9 - fbn); end if;
                        elsif qc(17) = '0' then m := resize(o_mod, 14);
                        else m := (others => '0'); end if;
                        pa <= ph(18 downto 9) + unsigned(m(9 downto 0));
                    when 6 =>
                        if pa(8) = '1' then la <= not pa(7 downto 0); else la <= pa(7 downto 0); end if;
                        sgn <= pa(9); mute <= '0';
                        case qa(25 downto 24) is
                            when "01" => mute <= pa(9);
                            when "10" => sgn <= '0';
                            when "11" => sgn <= '0'; mute <= pa(8);
                            when others => null;
                        end case;
                    when 8  => att <= resize(lq, 13) + (tot & "000");
                    when 9  => xa <= att(7 downto 0);
                    when 11 => mag <= resize(shift_right(shift_left(resize(xq, 12) + 1024, 1), to_integer(att(12 downto 8))), 12);
                    when 12 =>
                        o <= signed(resize(mag, 13));
                        if mute = '1' or tot = 511 then o <= (others => '0'); elsif sgn = '1' then o <= -signed(resize(mag, 13)); end if;
                        ws <= tg & std_logic_vector(st) & std_logic_vector(env) & std_logic_vector(ph); s_we <= '1';
                    when 13 =>
                        if op(0) = '0' then o_mod <= o; wf <= qf(12 downto 0) & std_logic_vector(o); f_we <= '1'; end if;
                        if op(0) = '1' or qc(17) = '1' then
                            if qc(18) = '1' then al <= al + o; end if;
                            if qc(19) = '1' then ar <= ar + o; end if;
                        end if;
                    when others => null;
                end case;
            end if;

            -- Mischen: Musik * Lautstaerke / 64 + Effekte
            case cnt is
                when 700 => ml <= resize(al * signed('0' & gain), 28); mr <= resize(ar * signed('0' & gain), 28); ra <= rpos;
                when 702 => ra <= rpos + 1;
                when 703 => r0 <= ring_q;
                when 705 => r1 <= ring_q;
                when 706 => dl <= resize(signed(r1(15 downto 0)), 17) - signed(r0(15 downto 0)); dr <= resize(signed(r1(31 downto 16)), 17) - signed(r0(31 downto 16));
                when 707 => pl <= dl * signed('0' & frac(15 downto 8)); pr <= dr * signed('0' & frac(15 downto 8));
                when 708 => pl <= shift_right(pl, 8) + signed(r0(15 downto 0)); pr <= shift_right(pr, 8) + signed(r0(31 downto 16));
                when 709 => ml <= shift_right(ml, 6) + pl; mr <= shift_right(mr, 6) + pr;
                when 710 => ml <= ml - shift_right(hl, 10); mr <= mr - shift_right(hr, 10);   -- Hochpass, 8 Hz
                when 711 =>
                    hl <= hl + sat16(ml); hr <= hr + sat16(mr);
                    sl <= sat16(ml); sr <= sat16(mr); smp_stb <= '1';
                    if enable = '0' then sl <= (others => '0'); sr <= (others => '0'); end if;
                when others => null;
            end case;

            -- AD5302: zwei Worte, Datenwechsel mit steigender, Uebernahme mit fallender Flanke
            if dc = DIV / 3 - 1 then dc <= 0; else dc <= dc + 1; end if;
            if cnt = DIV - 1 then dc <= 0; end if;
            case dc is
                when 0 =>
                    v := resize(sl, 17) + el; if v > 32767 then v := to_signed(32767, 17); elsif v < -32768 then v := to_signed(-32768, 17); end if;
                    el <= signed('0' & v(7 downto 0)); word(31 downto 16) <= "0000" & not v(15) & std_logic_vector(v(14 downto 8)) & "0000";
                    v := resize(sr, 17) + er; if v > 32767 then v := to_signed(32767, 17); elsif v < -32768 then v := to_signed(-32768, 17); end if;
                    er <= signed('0' & v(7 downto 0)); word(15 downto 0) <= "1000" & not v(15) & std_logic_vector(v(14 downto 8)) & "0000";
                    DAC_SCLK <= '0'; DAC_LDACn <= '1';
                when 8 | 168 => DAC_SYNCn <= '0';
                when 144 | 304 => DAC_SYNCn <= '1';
                when 320 => DAC_LDACn <= '0';
                when 336 => DAC_LDACn <= '1';
                when others => null;
            end case;
            if (dc >= 12 and dc < 140) or (dc >= 172 and dc < 300) then
                if (dc - 12) mod 8 = 0 then DAC_SCLK <= '1'; DAC_SDATA <= word(31); word <= word(30 downto 0) & '0'; end if;
                if (dc - 12) mod 8 = 4 then DAC_SCLK <= '0'; end if;
            end if;
            if rst = '1' then DAC_SCLK <= '0'; DAC_SYNCn <= '1'; DAC_LDACn <= '1'; end if;
        end if;
    end process;
end architecture;
