------------------------------------------------------------------------
-- Spinnennetz - Schiessspiel fuer die Suska-IV-B (IV-BH, HDMI)
--
-- Eigenstaendiger Core ohne Suska-IP, Bild 640x480 @ 60 Hz.
-- Der Spieler ist eine Spinne am Rand ihres Netzes. Das Netz hat 16
-- Bahnen und wird von der Mitte (weit weg) zum Rand (vorn) gesehen. Aus
-- der Mitte krabbeln Insekten die Bahnen herauf:
--   Kaefer  : kriecht geradeaus, spuckt ab und zu eine Giftblase
--   Huepfer : springt unterwegs immer wieder in eine Nachbarbahn
--   Kokon   : langsam; getroffen platzt er in zwei Kaefer
-- Wer den Rand erreicht, kauert dort gepanzert (gelber Rahmen): Schuesse
-- prallen ab. Er springt Bahn fuer Bahn auf die Spinne zu; mitten im Sprung
-- ist er ungeschuetzt und wird von einem Schuss in der Start- oder Zielbahn
-- getroffen. Landet er in der Bahn der Spinne oder laeuft die Spinne in ihn
-- hinein, ist sofort ein Leben weg. Laeuft schon ein Gegner am Rand, nimmt
-- ein neuer die Gegenrichtung (Zange).
-- Sitzt er in der Bahn der Spinne, beisst er nach kurzer Zeit zu. Verliert
-- die Spinne ein Leben, fallen alle gepanzerten Gegner zurueck in die
-- Mitte und verlieren ihren Panzer. Giftblasen, die
-- in der Bahn der Spinne den Rand erreichen, kosten ebenfalls ein Leben.
-- Die Spinne schiesst die Bahn hinunter. Einmal je Welle loest sie ein
-- Netzbeben aus: der erste Einsatz je Welle erledigt alle Gegner, auch die
-- gepanzerten, der zweite nur noch einen (bevorzugt am Rand). Eine
-- Welle ist geschafft, wenn kein Gegner mehr uebrig ist.
-- Jede Welle hat eine neue Netzform und neue Farben, offene und
-- geschlossene Formen wechseln sich ab.
--
-- Punkte: Kaefer 150, Huepfer 200, Kokon 100, Giftblase 25,
-- Wellenbonus 250 je Welle. 3 Leben, alle 10000 Punkte ein weiteres.
--
-- Ablauf wie die anderen Spiele: Titelbild mit "PRESS BUTTON TO PLAY",
-- Feuer startet. Kommt IDLE_SEC Sekunden keine Eingabe (im Spiel viermal
-- so lange), spielt der Computer vor. Feuer startet dann ein Spiel, jede
-- andere Eingabe fuehrt zum Titelbild. Nach "GAME OVER" ist Feuer 3 s
-- gesperrt.
--
-- Steuerung (ueber den AVR, IKBD-Protokoll), alles gleichzeitig nutzbar:
--   Driving Control.: an Joystick 1, eine Raste = eine Bahn,
--                     links drehen = gegen den Uhrzeigersinn
--   Maus            : waagerecht bewegen, linke Taste feuert,
--                     rechte Taste Netzbeben
--   Tastatur        : Cursor links/rechts (oder A/D), Leertaste feuert,
--                     B, Return oder Cursor runter: Netzbeben
--   Joystick 1      : links/rechts, Feuer, runter = Netzbeben
-- Feuer gehalten schiesst laufend. Die Maus ist eingeschaltet; Joystick 0
-- teilt sich beim Atari den Anschluss mit ihr und wird nicht gemeldet.
--
-- Schalter (CONFIG, '1' = oben): CONFIG(10): Ton an/aus.
-- LEDs: LED1 Herzschlag, LED2 Byte vom AVR, LED3 Driving Controller
--       erkannt, LED4 PLL nicht eingerastet.
--
-- Darstellung mit Bildspeicher: 640x480 Bildpunkte zu 2 Bit (0 Hinter-
-- grund, 1 Netz, 2 Gegner, 3 Spinne/Schuesse), doppelt, im internen RAM.
-- Waehrend ein Puffer angezeigt wird, wird der andere geloescht und neu
-- gezeichnet: Linien aus einer Liste von Objekten, je ein Bildpunkt pro
-- Takt (Bresenham). Der Speicher ist in 16 Baenke geteilt (Bildpunkt x
-- liegt in Bank x mod 16), so loescht ein Takt 16 Bildpunkte und die
-- Anzeige liest alle 16 Baenke an derselben Adresse. Eine Bank haelt
-- beide Puffer (2 x 19200 Worte zu 2 Bit) in zehn M9K.
-- Eckpunkte: Jede Netzform hat 65 Punkte am Rand (Viertel einer Bahn)
-- relativ zum Fluchtpunkt; ein Punkt in Tiefe d (0 = Mitte, 63 = Rand)
-- ist Fluchtpunkt + Randpunkt * TDEP(d) / 256.
------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity SPINNENNETZ_IV_B is
    generic(
        HDMI_FORMAT      : boolean := true; -- IV-BH; false = IV-BV (VGA-DAC)
        INIT_WAIT_FRAMES : integer range 1 to 63 := 30;
        IDLE_SEC         : integer range 1 to 60 := 15; -- ohne Eingabe so lange bis zur Vorfuehrung
        START_LIVES      : integer range 1 to 7 := 3;
        SD_PWR_WAIT      : integer := 6300000; -- Karte aus- und einschalten, je 0,25 s
        SIM_FAST_TICK    : boolean := false  -- nur Simulation: Spieltakt pro Zeile statt pro Bild
    );
    port(
        CLK_IN6     : in  std_logic; -- 16 MHz
        RESET_COREn : in  std_logic;
        RESETn      : in  std_logic;
        CONFIG      : in  std_logic_vector(1 to 10);

        V_R         : out std_logic_vector(9 downto 0);
        V_G         : out std_logic_vector(9 downto 0);
        V_B         : out std_logic_vector(9 downto 0);
        V_HSYNC     : out std_logic;
        V_VSYNC     : out std_logic;
        VDAC_CLK    : out std_logic;

        KEYB_RxD    : in  std_logic;
        KEYB_TxD    : out std_logic;

        DAC_SCLK    : out std_logic;
        DAC_SDATA   : out std_logic;
        DAC_SYNCn   : out std_logic;
        DAC_LDACn   : out std_logic;

        -- SD-Karte (grosser Slot) fuer die Bestenliste
        SDC1_CDn    : in  std_logic := '1';
        SDC1_WP     : in  std_logic := '1';
        SDC1_MISO   : in  std_logic := '1';
        SDC1_PWRn   : out std_logic;
        SDC1_CSn    : out std_logic;
        SDC1_CLK    : out std_logic;
        SDC1_MOSI   : out std_logic;

        LED1        : out std_logic;
        LED2        : out std_logic;
        LED3        : out std_logic;
        LED4        : out std_logic
    );
end entity SPINNENNETZ_IV_B;

architecture rtl of SPINNENNETZ_IV_B is

    component PLL_25M is
        port(areset : in std_logic; inclk0 : in std_logic; c0 : out std_logic; locked : out std_logic);
    end component;

    -- 640x480@60
    constant H_VIS   : integer := 640;
    constant H_FP    : integer := 16;
    constant H_SYNC  : integer := 96;
    constant H_TOTAL : integer := 800;
    constant V_VIS   : integer := 480;
    constant V_FP    : integer := 10;
    constant V_SYNC  : integer := 2;
    constant V_TOTAL : integer := 525;

    constant NE      : integer := 12;    -- Gegner gleichzeitig
    constant NP      : integer := 6;     -- eigene Schuesse
    constant NG      : integer := 4;     -- Giftblasen
    constant NX      : integer := 6;     -- Explosionen
    constant Z_RIM   : integer := 504;   -- Tiefe am Rand (8 Schritte je Tiefenstufe)
    constant LIVES0  : integer := START_LIVES;
    constant DIE_FR  : integer := 90;    -- Dauer der Explosion der Spinne
    constant JUMP_FR : integer := 8;     -- Dauer eines Sprungs am Rand
    constant MSG_FR  : integer := 90;    -- GET READY / WAVE CLEARED
    constant IDLE_FR : integer := IDLE_SEC * 60;
    constant FB_WORDS: integer := 19200; -- 640 / 16 * 480 je Puffer und Bank

    -- Netzformen (aus gen.py)
    type qrom_t is array (0 to 8 * 65 - 1) of integer range -512 to 511;
    type sh_int_t is array (0 to 7) of integer range 0 to 639;
    type tdep_t is array (0 to 71) of integer range 0 to 511;
-- erzeugt von gen.py: Netzformen, Viertelpunkte relativ zum Fluchtpunkt
    constant QX_ROM : qrom_t := (
        38, 19, 0, -19, -38, -56, -74, -91, -109, -122, -136, -149, -163, -170, -178, -185,
        -192, -192, -192, -192, -192, -185, -178, -170, -163, -149, -136, -122, -109, -91, -74, -56,
        -38, -19, 0, 19, 38, 56, 74, 91, 109, 122, 136, 149, 163, 170, 178, 185,
        192, 192, 192, 192, 192, 185, 178, 170, 163, 149, 136, 122, 109, 91, 74, 56,
        38, 0, -24, -47, -70, -94, -118, -141, -164, -188, -188, -188, -188, -188, -188, -188,
        -188, -188, -188, -188, -188, -188, -188, -188, -188, -188, -164, -141, -118, -94, -70, -47,
        -24, 0, 24, 47, 70, 94, 118, 141, 164, 188, 188, 188, 188, 188, 188, 188,
        188, 188, 188, 188, 188, 188, 188, 188, 188, 188, 164, 141, 118, 94, 70, 47,
        24, 0, -280, -279, -277, -276, -275, -271, -267, -263, -259, -252, -246, -239, -233, -224,
        -215, -207, -198, -187, -177, -166, -156, -143, -131, -119, -107, -94, -81, -68, -55, -41,
        -27, -14, 0, 14, 27, 41, 55, 68, 81, 94, 107, 119, 131, 143, 156, 166,
        177, 187, 198, 207, 215, 224, 233, 239, 246, 252, 259, 263, 267, 271, 275, 276,
        277, 279, 280, 0, -11, -21, -32, -43, -68, -92, -117, -141, -132, -122, -113, -103,
        -128, -152, -176, -200, -176, -152, -128, -103, -113, -122, -132, -141, -117, -92, -68, -43,
        -32, -21, -11, 0, 11, 21, 32, 43, 68, 92, 117, 141, 132, 122, 113, 103,
        128, 152, 176, 200, 176, 152, 128, 103, 113, 122, 132, 141, 117, 92, 68, 43,
        32, 21, 11, 0, 0, -19, -39, -58, -77, -97, -116, -135, -155, -174, -193, -213,
        -232, -220, -209, -197, -186, -174, -162, -151, -139, -128, -116, -104, -93, -81, -70, -58,
        -46, -35, -23, -12, 0, 12, 23, 35, 46, 58, 70, 81, 93, 104, 116, 128,
        139, 151, 162, 174, 186, 197, 209, 220, 232, 213, 193, 174, 155, 135, 116, 97,
        77, 58, 39, 19, 0, -280, -271, -262, -254, -245, -236, -228, -219, -210, -201, -192,
        -184, -175, -166, -158, -149, -140, -131, -122, -114, -105, -96, -88, -79, -70, -61, -52,
        -44, -35, -26, -18, -9, 0, 9, 18, 26, 35, 44, 52, 61, 70, 79, 88,
        96, 105, 114, 122, 131, 140, 149, 158, 166, 175, 184, 192, 201, 210, 219, 228,
        236, 245, 254, 262, 271, 280, 36, 18, 0, -18, -36, -45, -54, -63, -72, -81,
        -90, -98, -107, -126, -144, -163, -181, -181, -181, -181, -181, -163, -144, -126, -107, -98,
        -90, -81, -72, -63, -54, -45, -36, -18, 0, 18, 36, 45, 54, 63, 72, 81,
        90, 98, 107, 126, 144, 163, 181, 181, 181, 181, 181, 163, 144, 126, 107, 98,
        90, 81, 72, 63, 54, 45, 36, -280, -271, -262, -254, -245, -236, -228, -219, -210,
        -201, -192, -184, -175, -166, -158, -149, -140, -131, -122, -114, -105, -96, -88, -79, -70,
        -61, -52, -44, -35, -26, -18, -9, 0, 9, 18, 26, 35, 44, 52, 61, 70,
        79, 88, 96, 105, 114, 122, 131, 140, 149, 158, 166, 175, 184, 192, 201, 210,
        219, 228, 236, 245, 254, 262, 271, 280);
    constant QY_ROM : qrom_t := (
        216, 216, 216, 216, 216, 209, 202, 194, 187, 173, 160, 146, 133, 115, 98, 80,
        62, 43, 24, 5, -14, -32, -50, -67, -85, -98, -112, -125, -139, -146, -154, -161,
        -168, -168, -168, -168, -168, -161, -154, -146, -139, -125, -112, -98, -85, -67, -50, -32,
        -14, 5, 24, 43, 62, 80, 98, 115, 133, 146, 160, 173, 187, 194, 202, 209,
        216, 212, 212, 212, 212, 212, 212, 212, 212, 212, 188, 165, 142, 118, 94, 71,
        48, 24, 0, -23, -46, -70, -94, -117, -140, -164, -164, -164, -164, -164, -164, -164,
        -164, -164, -164, -164, -164, -164, -164, -164, -164, -164, -140, -117, -94, -70, -46, -23,
        0, 24, 48, 71, 94, 118, 142, 165, 188, 212, 212, 212, 212, 212, 212, 212,
        212, 212, 140, 149, 157, 166, 174, 183, 191, 199, 207, 215, 223, 230, 238, 244,
        251, 258, 264, 270, 275, 281, 286, 290, 294, 299, 303, 305, 308, 310, 313, 313,
        314, 315, 316, 315, 314, 313, 313, 310, 308, 305, 303, 299, 294, 290, 286, 281,
        275, 270, 264, 258, 251, 244, 238, 230, 223, 215, 207, 199, 191, 183, 174, 166,
        157, 149, 140, 220, 196, 172, 148, 123, 133, 142, 152, 161, 137, 112, 88, 63,
        52, 41, 31, 20, 9, -1, -12, -23, -48, -72, -97, -121, -112, -102, -93, -83,
        -108, -132, -156, -180, -156, -132, -108, -83, -93, -102, -112, -121, -97, -72, -48, -23,
        -12, -1, 9, 20, 31, 41, 52, 63, 88, 112, 137, 161, 152, 142, 133, 123,
        148, 172, 196, 220, 180, 180, 180, 180, 180, 180, 180, 180, 180, 180, 180, 180,
        180, 160, 140, 121, 101, 81, 62, 42, 22, 2, -18, -37, -57, -77, -96, -116,
        -136, -156, -176, -195, -215, -195, -176, -156, -136, -116, -96, -77, -57, -37, -18, 2,
        22, 42, 62, 81, 101, 121, 140, 160, 180, 180, 180, 180, 180, 180, 180, 180,
        180, 180, 180, 180, 180, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320,
        320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320,
        320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320,
        320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320, 320,
        320, 320, 320, 320, 320, 320, 205, 205, 205, 205, 205, 187, 168, 150, 131, 122,
        114, 105, 96, 87, 78, 69, 60, 42, 24, 6, -12, -21, -30, -39, -48, -57,
        -66, -74, -83, -102, -120, -139, -157, -157, -157, -157, -157, -139, -120, -102, -83, -74,
        -66, -57, -48, -39, -30, -21, -12, 6, 24, 42, 60, 69, 78, 87, 96, 105,
        114, 122, 131, 150, 168, 187, 205, 256, 260, 264, 268, 272, 276, 280, 284, 288,
        292, 296, 300, 304, 308, 312, 316, 320, 316, 312, 308, 304, 300, 296, 292, 288,
        284, 280, 276, 272, 268, 264, 260, 256, 260, 264, 268, 272, 276, 280, 284, 288,
        292, 296, 300, 304, 308, 312, 316, 320, 316, 312, 308, 304, 300, 296, 292, 288,
        284, 280, 276, 272, 268, 264, 260, 256);
    constant SH_CX : sh_int_t := (320, 320, 320, 320, 320, 320, 320, 320);
    constant SH_CY : sh_int_t := (224, 224, 96, 228, 258, 90, 224, 90);
    constant SH_START : sh_int_t := (0, 1, 7, 0, 2, 7, 0, 4);
    constant SH_CLOSED : std_logic_vector(0 to 7) := "11011010";
    constant TDEP : tdep_t := (
        43, 43, 44, 45, 46, 47, 48, 49, 51, 52, 54, 56, 58, 60, 62, 64, 67, 69,
        72, 74, 77, 80, 83, 85, 88, 92, 95, 98, 101, 105, 108, 111, 115, 119, 122, 126,
        130, 134, 138, 142, 146, 150, 154, 159, 163, 167, 172, 176, 181, 185, 190, 195, 200, 205,
        209, 214, 219, 224, 230, 235, 240, 245, 251, 256, 261, 267, 272, 278, 284, 289, 295, 301);

    -- Farben je Welle: Netz und Gegner
    type rgb_t is array (0 to 7) of std_logic_vector(23 downto 0);
    constant WEB_C : rgb_t := (x"3060FF", x"30D860", x"A050FF", x"30D0E0", x"E03040", x"D8C830", x"FF60B0", x"B8B8D0");
    constant ENE_C : rgb_t := (x"FF4040", x"F050F0", x"60FF60", x"FF9828", x"50E0FF", x"6080FF", x"C0FF40", x"FF5030");
    constant SPI_C : std_logic_vector(23 downto 0) := x"FFE850";

    -- Linienbilder der Objekte: (q0, d0) -> (q1, d1), q in Viertelbahnen ab
    -- dem linken Rand der Bahn, d in Tiefenstufen ab der Objekttiefe.
    -- Bei EXPL und DEATH ist (q1, d1) eine Richtung, die mit der Groesse
    -- t gestreckt wird (q1 * t / 2, d1 * t).
    type seg_t is record
        q0, d0, q1, d1 : integer range -8 to 63;
    end record;
    type seg_rom_t is array (0 to 47) of seg_t;
    constant SEGS : seg_rom_t := (
        (0, 0, 0, 63),                                                    -- 0 Speiche
        (0, 0, 4, 0), (0, 63, 4, 63), (0, 30, 2, 28), (2, 28, 4, 30),     -- 1 Ringe einer Bahn
        (0, 48, 2, 46), (2, 46, 4, 48),
        (2, 7, 1, 3), (1, 3, 2, -1), (2, -1, 3, 3), (3, 3, 2, 7),         -- 7 Spinne
        (0, 7, 4, -1), (4, 7, 0, -1),
        (2, 2, 2, -2), (1, 0, 3, 0),                                      -- 13 Schuss
        (0, 2, 4, -2), (4, 2, 0, -2), (0, 2, 4, 2), (0, -2, 4, -2),       -- 15 Kaefer
        (0, -2, 1, 2), (1, 2, 2, -1), (2, -1, 3, 2), (3, 2, 4, -2),       -- 19 Huepfer
        (2, 3, 0, 0), (0, 0, 2, -3), (2, -3, 4, 0), (4, 0, 2, 3), (1, 0, 3, 0), -- 23 Kokon
        (1, 2, 3, -2), (3, 2, 1, -2),                                     -- 28 Giftblase
        (2, 0, 2, 2), (2, 0, -2, 2), (2, 0, 2, -2), (2, 0, -2, -2),       -- 30 Explosion
        (2, 0, 0, 3), (2, 0, 0, -3),
        (2, 3, 2, 1), (2, 3, -2, 1), (2, 3, 2, -1), (2, 3, -2, -1),       -- 36 Spinne platzt
        (2, 3, 4, 0), (2, 3, -4, 0), (2, 3, 0, 2), (2, 3, 0, -2),
        (0, 3, 4, 3), (4, 3, 4, -3), (4, -3, 0, -3), (0, -3, 0, 3));      -- 44 Panzer (Rahmen)
    type obj_int_t is array (0 to 10) of integer range 0 to 47;
    --                                    Sp Ri Spi Sch Kae Hue Kok Gift Exp Death Panzer
    constant OBJ_FIRST : obj_int_t := (0, 1, 7,  13, 15, 19, 23, 28,  30, 36,   44);
    constant OBJ_NUM   : obj_int_t := (1, 6, 6,  2,  4,  4,  5,  2,   6,  8,    4);
    constant O_SPOKE_S : integer := 0;
    constant O_RING_S  : integer := 1;
    constant O_SPI_S   : integer := 2;
    constant O_SHOT_S  : integer := 3;
    constant O_ENE_S   : integer := 4;   -- + Gegnertyp
    constant O_GIFT_S  : integer := 7;
    constant O_EXPL_S  : integer := 8;
    constant O_DEATH_S : integer := 9;
    constant O_ARMOR_S : integer := 10;

    -- Ziffern
    type digit_rom_t is array(0 to 9) of std_logic_vector(6 downto 0);
    constant DSEG : digit_rom_t := (
        "1111110", "0110000", "1101101", "1111001", "0110011",
        "1011011", "1011111", "1110000", "1111111", "1111011");

    function digit_on(d : integer range 0 to 9; qx, qy, w, h, t : integer) return boolean is
        variable s : std_logic_vector(6 downto 0);
        variable m0, m1 : integer;
    begin
        if qx < 0 or qx >= w or qy < 0 or qy >= h then
            return false;
        end if;
        s := DSEG(d);
        m0 := h / 2 - t / 2; m1 := m0 + t - 1;
        if s(6) = '1' and qy < t then return true; end if;
        if s(5) = '1' and qx >= w - t and qy <= m1 then return true; end if;
        if s(4) = '1' and qx >= w - t and qy >= m0 then return true; end if;
        if s(3) = '1' and qy >= h - t then return true; end if;
        if s(2) = '1' and qx < t and qy >= m0 then return true; end if;
        if s(1) = '1' and qx < t and qy <= m1 then return true; end if;
        if s(0) = '1' and qy >= m0 and qy <= m1 then return true; end if;
        return false;
    end function;

    function clamp(v, lo, hi : integer) return integer is
    begin
        if v < lo then return lo; elsif v > hi then return hi; else return v; end if;
    end function;

    -- kuerzester Schritt von Bahn a nach Bahn b (-8..8); offenes Netz: ohne Umlauf
    function lane_step(a, b : integer range 0 to 15; closed : std_logic) return integer is
        variable d : integer range -15 to 15;
    begin
        d := b - a;
        if closed = '1' then
            if d > 8 then d := d - 16; elsif d < -8 then d := d + 16; end if;
        end if;
        return d;
    end function;

    -- Bahn um s weiter, geschlossen mit Umlauf, offen am Ende festhalten
    function lane_add(a : integer range 0 to 15; s : integer; closed : std_logic) return integer is
        variable v : integer range -64 to 79;
    begin
        v := a + clamp(s, -48, 48);
        if closed = '1' then
            return v mod 16;
        else
            return clamp(v, 0, 15);
        end if;
    end function;

    signal clk       : std_logic;
    signal locked    : std_logic;
    signal rstc_s, rsts_s : std_logic_vector(1 downto 0) := "00";
    signal rst       : std_logic;
    signal cfg_s1, cfg_s2 : std_logic_vector(1 to 10);

    signal hcnt      : integer range 0 to H_TOTAL - 1 := 0;
    signal vcnt      : integer range 0 to V_TOTAL - 1 := 0;
    -- nur Simulation: '1' haelt SIM_FAST_TICK an, dann kommt frame_tick
    -- wieder einmal pro Bild (fuer Screenshots aus der Testbench)
    signal sim_hold  : std_logic := '0';
    signal frame_tick: std_logic := '0';
    signal fcnt      : unsigned(5 downto 0) := (others => '0');

    -- Eingaben
    signal keys      : std_logic_vector(0 to 127);
    signal joy0, joy1 : std_logic_vector(7 downto 0);
    signal rx_strobe : std_logic;
    signal m_strobe  : std_logic;
    signal m_dx, m_dy : integer range -128 to 127;
    signal m_btn     : std_logic_vector(1 downto 0);
    signal j_up, j_down, j_left, j_right, j_fire : std_logic;
    signal drv_delta : integer range -32 to 32;
    signal drv_det   : std_logic_vector(0 to 1);
    signal macc_x    : integer range -2048 to 2047 := 0;
    signal mpos      : integer range -63 to 63 := 0;
    signal fire_old  : std_logic := '0';
    signal fire_hold : std_logic := '0';
    signal quake_old : std_logic := '0';
    signal rep_l, rep_r : integer range 0 to 15 := 0;
    signal held_l, held_r : std_logic := '0';

    -- Spielzustand
    type lane_arr_t is array (natural range <>) of integer range 0 to 15;
    type z_arr_t    is array (natural range <>) of integer range 0 to 511;
    type t_arr_t    is array (natural range <>) of integer range 0 to 63;
    type typ_arr_t  is array (natural range <>) of integer range 0 to 2;
    signal pl        : integer range 0 to 15 := 0;      -- Bahn der Spinne
    signal sh        : integer range 0 to 7 := 0;       -- Netzform
    signal closed    : std_logic := '1';
    signal p_on      : std_logic_vector(0 to NP - 1) := (others => '0');
    signal p_lane    : lane_arr_t(0 to NP - 1) := (others => 0);
    signal p_z       : z_arr_t(0 to NP - 1) := (others => 0);
    signal p_next    : integer range 0 to NP - 1 := 0;
    signal shot_tmr  : integer range 0 to 7 := 0;
    signal e_on      : std_logic_vector(0 to NE - 1) := (others => '0');
    signal e_rim     : std_logic_vector(0 to NE - 1) := (others => '0');
    signal e_jmp     : std_logic_vector(0 to NE - 1) := (others => '0');  -- springt gerade am Rand
    signal e_jdir    : std_logic_vector(0 to NE - 1) := (others => '0');  -- Sprungrichtung, '1' = Bahn + 1
    signal e_pinc    : std_logic_vector(0 to NE - 1) := (others => '0');  -- Zange: feste Richtung
    signal e_tl      : lane_arr_t(0 to NE - 1) := (others => 0);          -- Zielbahn des Sprungs
    signal e_typ     : typ_arr_t(0 to NE - 1) := (others => 0);
    signal e_lane    : lane_arr_t(0 to NE - 1) := (others => 0);
    signal e_z       : z_arr_t(0 to NE - 1) := (others => 0);
    signal e_tmr     : t_arr_t(0 to NE - 1) := (others => 0);
    signal e_atpl    : std_logic_vector(0 to NE - 1);
    signal g_on      : std_logic_vector(0 to NG - 1) := (others => '0');
    signal g_lane    : lane_arr_t(0 to NG - 1) := (others => 0);
    signal g_z       : z_arr_t(0 to NG - 1) := (others => 0);
    signal g_next    : integer range 0 to NG - 1 := 0;
    signal x_on      : std_logic_vector(0 to NX - 1) := (others => '0');
    signal x_lane    : lane_arr_t(0 to NX - 1) := (others => 0);
    signal x_d       : t_arr_t(0 to NX - 1) := (others => 0);
    signal x_t       : t_arr_t(0 to NX - 1) := (others => 0);
    signal x_next    : integer range 0 to NX - 1 := 0;

    signal lives     : integer range 0 to 7 := LIVES0;
    signal wave      : integer range 1 to 99 := 1;
    signal score     : integer range 0 to 999999 := 0;
    signal next_life : integer range 0 to 1048575 := 10000;
    type bcd6_t is array (0 to 5) of integer range 0 to 9;
    signal score_bcd : bcd6_t := (others => 0);
    signal over      : std_logic := '1';  -- kein Spiel aktiv (Titel oder Spielende)
    signal die_tmr   : integer range 0 to 127 := 0;
    signal ready_tmr : integer range 0 to 127 := 0;
    signal clear_tmr : integer range 0 to 127 := 0;
    signal quake_tmr : integer range 0 to 31 := 0;
    signal quake_now : std_logic := '0';
    signal quake_n   : integer range 0 to 2 := 2;  -- Netzbeben in dieser Welle noch frei (2, 1, 0)
    signal quake_one : std_logic := '0';  -- zweites Netzbeben: nur ein Gegner
    signal q_sel     : integer range 0 to NE := NE;  -- Opfer des zweiten Netzbebens (NE = keins)
    signal q_rim, q_web : integer range 0 to NE := NE;
    signal rim_n, rim_n_acc : integer range 0 to 2 := 0;  -- Gegner am Rand (gesaettigt)
    signal rim_d, rim_d_acc : std_logic := '0';           -- Richtung eines davon
    signal rim_mask, rim_mask_acc : std_logic_vector(0 to 15) := (others => '0');  -- belegte Randbahnen
    signal dbg_jkill : std_logic := '0';  -- nur Testbench: Gegner im Sprung getroffen
    signal dbg_qn, dbg_qk : integer range 0 to 15 := 0;  -- nur Testbench: Gegner und Opfer beim letzten Netzbeben
    signal dbg_qrim  : std_logic := '0';                 -- nur Testbench: letztes Opfer war am Rand
    signal to_spawn  : integer range 0 to 63 := 0;
    signal spawn_tmr : integer range 0 to 127 := 0;
    signal spawn_req : std_logic := '0';
    signal split_n   : integer range 0 to 2 := 0;
    signal split_lane: integer range 0 to 15 := 0;
    signal split_z   : integer range 0 to 511 := 0;
    signal spd       : integer range 1 to 7 := 2;
    signal sp_int    : integer range 0 to 127 := 80;
    signal rim_int   : integer range 0 to 63 := 36;
    signal fire_th   : integer range 0 to 15 := 1;
    signal lfsr      : std_logic_vector(31 downto 0) := x"6A3B19C5";

    type mode_t is (M_TITLE, M_PLAY, M_DEMO, M_OVER);
    signal mode      : mode_t := M_TITLE;
    signal idle_cnt  : integer range 0 to 4 * 60 * 60 := 0;
    signal over_tmr  : integer range 0 to 255 := 0;
    signal msg_big, msg_small : integer range 0 to 15 := 0;
    signal txt_pix, txt_box : std_logic;
    -- Bestenliste
    signal hs_check, hs_entry, hs_inv, hs_fire, hs_show : std_logic := '0';
    signal hs_step   : integer range -3 to 3 := 0;
    signal hs_pix, hs_hl, hs_box : std_logic;
    signal hs_score  : std_logic_vector(23 downto 0);
    signal hs_inv_old : std_logic := '0'; -- im letzten Bild lief die Eingabe
    signal hs_col    : std_logic_vector(23 downto 0);

    -- Cheats und Danksagung
    signal sec_armed, sec_skip, sec_cred, hs_egg : std_logic;
    signal en_code, en_skip, en_cred : std_logic;
    signal armed_old, skip_req : std_logic := '0';
    signal cheated   : std_logic := '0';  -- Punkte zaehlen nicht fuer die Bestenliste
    signal cr_pix, cr_hl, cr_box : std_logic;
    signal s1_col    : std_logic_vector(23 downto 0) := (others => '1');
    constant LIVES_C : integer := 7;      -- mit Cheat
    signal over_tab  : std_logic := '0';  -- nach GAME OVER: Bestenliste zeigen
    signal auto_tl   : integer range 0 to 15 := 0;
    signal auto_tmr  : integer range 0 to 15 := 0;
    signal a_prio    : integer range -1 to 1023 := -1;
    signal a_lane    : integer range 0 to 15 := 0;
    signal a_near    : std_logic := '0';

    signal snd_start : std_logic := '0';
    signal snd_id    : integer range 0 to 15 := 0;
    signal hb        : std_logic := '0';
    signal act_cnt   : integer range 0 to 7 := 0;

    type eng_t is (E_IDLE, E_INPUT, E_PSHOT, E_ENEMY, E_GIFT, E_COLL, E_FREE, E_AUTO, E_AUTO2,
                   E_WAVE, E_BCD, E_DONE);
    signal eng       : eng_t := E_IDLE;
    signal idx       : integer range 0 to 15 := 0;
    signal bcd_sh    : unsigned(43 downto 0) := (others => '0');
    signal bcd_cnt   : integer range 0 to 20 := 0;

    -- Zeichnen
    type dstate_t is (D_IDLE, D_CLEAR, D_OBJ, D_GEN, D_VA, D_VB, D_WAIT, D_PEND, D_FIN);
    signal dstate    : dstate_t := D_IDLE;
    type oph_t is (O_SPOKE, O_RING, O_SPIDER, O_PSHOT, O_ENEMY, O_ARMOR, O_GIFT, O_EXPL, O_END);
    signal oph       : oph_t := O_SPOKE;
    signal oi        : integer range 0 to 16 := 0;
    signal li        : integer range 0 to 7 := 0;
    signal o_shape   : integer range 0 to 10 := 0;
    signal o_q       : integer range -4 to 68 := 0;  -- linker Rand der Bahn in Viertelbahnen
    signal o_d       : integer range 0 to 71 := 0;
    signal o_t       : integer range 0 to 7 := 1;
    signal o_col     : std_logic_vector(1 downto 0) := "01";
    signal va_q, vb_q : integer range 0 to 64 := 0;
    signal va_d, vb_d : integer range 0 to 71 := 0;
    signal got_a     : std_logic := '0';
    signal buf_draw  : std_logic := '0';
    signal clr_cnt   : integer range 0 to FB_WORDS - 1 := 0;
    signal draw_cyc  : integer range 0 to 1048575 := 0;
    signal draw_last : integer range 0 to 1048575 := 0;  -- fuer die Testbench
    signal draw_max  : integer range 0 to 1048575 := 0;
    signal draw_skip : integer range 0 to 65535 := 0;    -- Bilder, in denen das Zeichnen nicht fertig war

    -- Eckpunkt-Rechenwerk (4 Stufen)
    signal vin_v, vin_tag : std_logic := '0';
    signal vin_q     : integer range 0 to 64 := 0;
    signal vin_d     : integer range 0 to 71 := 0;
    signal v1_v, v1_tag, v2_v, v2_tag, v3_v, v3_tag, v4_v, v4_tag : std_logic := '0';
    signal v1_a      : integer range 0 to 8 * 65 - 1 := 0;
    signal v1_t, v2_t : integer range 0 to 511 := 0;
    signal v2_rx, v2_ry : integer range -512 to 511 := 0;
    signal v3_mx, v3_my : integer range -262144 to 262143 := 0;
    signal v4_x      : integer range 0 to 639 := 0;
    signal v4_y      : integer range 0 to 479 := 0;

    -- Linienzeichner
    signal ln_start  : std_logic := '0';
    signal ln_x0, ln_x1 : integer range 0 to 639 := 0;
    signal ln_y0, ln_y1 : integer range 0 to 479 := 0;
    signal ln_col    : std_logic_vector(1 downto 0) := "00";
    signal ld_busy   : std_logic := '0';
    signal ld_x, ld_xe : integer range 0 to 639 := 0;
    signal ld_y, ld_ye : integer range 0 to 479 := 0;
    signal ld_dx     : integer range 0 to 1023 := 0;
    signal ld_dy     : integer range -1023 to 0 := 0;
    signal ld_sx, ld_sy : std_logic := '0';  -- '1' = rueckwaerts
    signal ld_err    : integer range -2048 to 2047 := 0;
    signal ld_col    : std_logic_vector(1 downto 0) := "00";
    signal pt_v      : std_logic := '0';
    signal pt_x      : integer range 0 to 639 := 0;
    signal pt_y      : integer range 0 to 479 := 0;
    signal pt_col    : std_logic_vector(1 downto 0) := "00";

    -- Bildspeicher: 16 Baenke, je zwei Puffer hintereinander
    signal wr_addr   : integer range 0 to 2 * FB_WORDS - 1 := 0;
    signal wr_we     : std_logic_vector(0 to 15) := (others => '0');
    signal wr_d      : std_logic_vector(1 downto 0) := "00";
    signal rd_addr   : integer range 0 to 2 * FB_WORDS - 1 := 0;
    signal wr_au, rd_au : unsigned(15 downto 0);
    type fbq_t is array (0 to 15) of std_logic_vector(1 downto 0);
    signal fb_q      : fbq_t;

    -- Bildaufbau
    signal s1_fb     : integer range 0 to 3 := 0;
    signal s1_hud, s1_dig, s1_life, s1_qk, s1_txt, s1_tbox, s1_de : boolean := false;
    signal s1_bg_b   : unsigned(7 downto 0) := (others => '0');
    signal s1_hs, s1_vs : std_logic := '1';

begin

    I_PLL: PLL_25M port map(areset => '0', inclk0 => CLK_IN6, c0 => clk, locked => locked);

    VDAC_CLK <= not clk; -- Uebernahme in Pixelmitte, wie Suska-Videl (DOTCK <= not VBASE_CLK)

    P_SYNC: process(clk)
    begin
        if rising_edge(clk) then
            rstc_s <= rstc_s(0) & RESET_COREn;
            rsts_s <= rsts_s(0) & RESETn;
            cfg_s1 <= CONFIG;
            cfg_s2 <= cfg_s1;
        end if;
    end process;

    rst <= not locked or not rstc_s(1) or not rsts_s(1);

    I_IKBD: entity work.IKBD
        generic map(INIT_WAIT_FRAMES => INIT_WAIT_FRAMES, MOUSE => true)
        port map(
            clk => clk, rst => rst, frame_tick => frame_tick,
            rxd => KEYB_RxD, txd => KEYB_TxD,
            keys => keys, joy0 => joy0, joy1 => joy1,
            mouse_strobe => m_strobe, mouse_dx => m_dx, mouse_dy => m_dy, mouse_btn => m_btn,
            rx_strobe => rx_strobe, rx_byte => open);

    I_DRIVE: entity work.DRIVE_INPUT
        port map(
            clk => clk, rst => rst, frame_tick => frame_tick, joy0 => joy0, joy1 => joy1,
            up => j_up, down => j_down, left => j_left, right => j_right, fire => j_fire,
            delta => drv_delta, det => drv_det);

    I_SOUND: entity work.SN_SOUND
        port map(
            clk => clk, rst => rst, enable => cfg_s2(10), frame_tick => frame_tick,
            snd_start => snd_start, snd_id => snd_id,
            DAC_SCLK => DAC_SCLK, DAC_SDATA => DAC_SDATA, DAC_SYNCn => DAC_SYNCn, DAC_LDACn => DAC_LDACn);

    ------------------------------------------------------------------
    -- Zaehler; frame_tick am Ende der letzten sichtbaren Zeile
    ------------------------------------------------------------------
    P_TIMING: process(clk)
    begin
        if rising_edge(clk) then
            frame_tick <= '0';
            if locked = '0' then
                hcnt <= 0; vcnt <= 0;
            elsif hcnt = H_TOTAL - 1 then
                hcnt <= 0;
                if vcnt = V_TOTAL - 1 then vcnt <= 0; else vcnt <= vcnt + 1; end if;
                if vcnt = V_VIS - 1 or (SIM_FAST_TICK and sim_hold = '0') then frame_tick <= '1'; end if;
            else
                hcnt <= hcnt + 1;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Spiel-Engine
    ------------------------------------------------------------------
    P_GAME: process(clk)
        variable mx, st, v, w, n, pr : integer;
        variable qn, qk : integer range 0 to 15;
        variable fire, user, fire_edge, quake, left_k, right_k : std_logic;
        variable snd_on : boolean;
        variable s_id   : integer range 0 to 15;
        variable active : boolean;
        variable sh_n   : integer range 0 to 7;
        variable hit    : integer range 0 to NE;
        variable sh44   : unsigned(43 downto 0);
        variable rnd    : std_logic_vector(9 downto 0);

        procedure sound(id : integer) is
        begin
            if not snd_on or id > s_id then snd_on := true; s_id := id; end if;
        end procedure;

        procedure add_score(p : integer) is
        begin
            score <= clamp(score + p, 0, 999999);
        end procedure;

        procedure explode(l : integer; z : integer) is
        begin
            x_on(x_next) <= '1'; x_lane(x_next) <= l; x_d(x_next) <= z / 8; x_t(x_next) <= 0;
            if x_next = NX - 1 then x_next <= 0; else x_next <= x_next + 1; end if;
        end procedure;

        -- Werte einer Welle
        procedure setup_wave(wv : integer) is
            variable s : integer range 0 to 7;
        begin
            s := (wv - 1) mod 8;
            sh <= s; closed <= SH_CLOSED(s); pl <= SH_START(s);
            to_spawn <= clamp(8 + 2 * wv, 0, 30);
            spawn_tmr <= 40; spawn_req <= '0'; split_n <= 0;
            quake_n <= 2;
            spd <= clamp(2 + (wv - 1) / 2, 1, 6);
            sp_int <= clamp(84 - 8 * wv, 24, 127);
            rim_int <= clamp(38 - 3 * wv, 12, 63);
            fire_th <= clamp(1 + wv / 2, 1, 6);
        end procedure;

        procedure clear_objects is
        begin
            e_on <= (others => '0'); p_on <= (others => '0'); g_on <= (others => '0'); x_on <= (others => '0');
        end procedure;

        -- neues Spiel (ov = '0') oder Titelbild (ov = '1')
        procedure new_game(ov : std_logic) is
        begin
            clear_objects;
            lives <= LIVES0; wave <= 1; score <= 0; next_life <= 10000;
            die_tmr <= 0; clear_tmr <= 0; quake_tmr <= 0;
            if ov = '0' then ready_tmr <= MSG_FR; else ready_tmr <= 0; end if;
            over <= ov;
            setup_wave(1);
            cheated <= '0'; skip_req <= '0';
        end procedure;

        -- nach new_game: Spiel mit Cheat, wenn der Code eingegeben wurde
        procedure cheat_start is
        begin
            if sec_armed = '1' then
                lives <= LIVES_C; cheated <= '1';
            end if;
        end procedure;

        function e_points(t : integer range 0 to 2) return integer is
        begin
            case t is
                when 0 => return 150;
                when 1 => return 200;
                when others => return 100;
            end case;
        end function;
    begin
        if rising_edge(clk) then
            -- Galois-LFSR, 32 Bit
            if lfsr(0) = '1' then
                lfsr <= ('0' & lfsr(31 downto 1)) xor x"80200003";
            else
                lfsr <= '0' & lfsr(31 downto 1);
            end if;
            rnd := lfsr(30) & lfsr(27) & lfsr(24) & lfsr(21) & lfsr(18) & lfsr(15) & lfsr(12) & lfsr(9) & lfsr(6) & lfsr(3);

            if rx_strobe = '1' then act_cnt <= 7; end if;
            snd_start <= '0';
            hs_check <= '0'; hs_inv <= '0';
            snd_on := false; s_id := 0;

            armed_old <= sec_armed;
            if sec_armed = '1' and armed_old = '0' then sound(14); end if;
            if hs_egg = '1' then sound(11); end if;
            if sec_skip = '1' then skip_req <= '1'; end if;
            active := over = '0' and die_tmr = 0 and ready_tmr = 0 and clear_tmr = 0;

            -- Mausbewegung sammeln
            if m_strobe = '1' then
                macc_x <= clamp(macc_x + m_dx, -2048, 2047);
            end if;

            if rst = '1' then
                new_game('1');
                mode <= M_TITLE; idle_cnt <= 0; over_tmr <= 0;
                over_tab <= '0'; eng <= E_IDLE; fire_old <= '0'; fire_hold <= '0'; quake_old <= '0';
                macc_x <= 0; mpos <= 0; held_l <= '0'; held_r <= '0';
            else
                case eng is
                    when E_IDLE =>
                        if frame_tick = '1' then
                            fcnt <= fcnt + 1;
                            if fcnt(4 downto 0) = 0 then hb <= not hb; end if;
                            if act_cnt /= 0 and rx_strobe = '0' then act_cnt <= act_cnt - 1; end if;
                            eng <= E_INPUT;
                        end if;

                    when E_INPUT =>
                        mx := macc_x;
                        if m_strobe = '1' then macc_x <= m_dx; else macc_x <= 0; end if;

                        -- Bahnwechsel: Driving Controller, Maus, Tasten/Joystick
                        st := -drv_delta;
                        v := clamp(mpos + mx, -200, 200);
                        if v >= 48 then st := st + 2; v := v - 48;
                        elsif v >= 24 then st := st + 1; v := v - 24;
                        elsif v <= -48 then st := st - 2; v := v + 48;
                        elsif v <= -24 then st := st - 1; v := v + 24;
                        end if;
                        mpos <= clamp(v, -23, 23);
                        left_k  := keys(16#4B#) or keys(16#1E#) or j_left;
                        right_k := keys(16#4D#) or keys(16#20#) or j_right;
                        held_l <= left_k; held_r <= right_k;
                        if left_k = '1' then
                            if held_l = '0' then st := st - 1; rep_l <= 12;
                            elsif rep_l = 0 then st := st - 1; rep_l <= 5;
                            else rep_l <= rep_l - 1; end if;
                        end if;
                        if right_k = '1' then
                            if held_r = '0' then st := st + 1; rep_r <= 12;
                            elsif rep_r = 0 then st := st + 1; rep_r <= 5;
                            else rep_r <= rep_r - 1; end if;
                        end if;
                        fire  := keys(16#39#) or j_fire or m_btn(1);
                        quake := keys(16#30#) or keys(16#1C#) or keys(16#50#) or j_down or m_btn(0);
                        fire_old <= fire;
                        fire_edge := fire and not fire_old;

                        user := '0';
                        if keys /= (keys'range => '0') or j_up = '1' or j_down = '1' or j_left = '1' or
                           j_right = '1' or j_fire = '1' or drv_delta /= 0 or mx /= 0 or m_strobe = '1' or m_btn /= "00" then
                            user := '1';
                        end if;
                        if user = '1' then idle_cnt <= 0;
                        elsif idle_cnt < 4 * IDLE_FR then idle_cnt <= idle_cnt + 1;
                        end if;

                        -- Vorfuehrung: alle 6 Bilder eine Bahn zum Ziel, feuert in Stoessen
                        -- (16 Bilder an, 16 aus), damit sie irgendwann verliert
                        if mode = M_DEMO then
                            if auto_tmr = 0 then auto_tmr <= 11; else auto_tmr <= auto_tmr - 1; end if;
                            st := 0;
                            if auto_tmr = 0 or auto_tmr = 6 or (a_near = '1' and (auto_tmr = 3 or auto_tmr = 9)) then
                                v := lane_step(pl, auto_tl, closed);
                                if v > 0 then st := 1; elsif v < 0 then st := -1; end if;
                            end if;
                            -- nie in eine Randbahn mit einem Gegner laufen
                            if rim_mask(lane_add(pl, st, closed)) = '1' then st := 0; end if;
                            quake := a_near and rnd(9) and rnd(8) and rnd(7);
                        end if;

                        if over = '0' and die_tmr = 0 and clear_tmr = 0 then
                            pl <= lane_add(pl, st, closed);
                        end if;

                        quake_old <= quake;
                        quake_now <= '0'; quake_one <= '0';
                        if quake = '1' and quake_old = '0' and active then
                            if quake_n = 2 then
                                quake_now <= '1'; quake_n <= 1; quake_tmr <= 24; sound(5);
                            elsif quake_n = 1 and q_sel /= NE then
                                quake_one <= '1'; quake_n <= 0; quake_tmr <= 12; sound(5);
                            end if;
                        end if;
                        if quake_tmr /= 0 then quake_tmr <= quake_tmr - 1; end if;

                        fire_hold <= '0';
                        hs_inv_old <= hs_entry;
                        case mode is
                            when M_TITLE =>
                                if fire_edge = '1' then
                                    new_game('0'); mode <= M_PLAY; cheat_start;
                                elsif idle_cnt >= IDLE_FR then
                                    new_game('0'); mode <= M_DEMO;
                                end if;
                            when M_PLAY =>
                                fire_hold <= fire;
                                if idle_cnt >= 4 * IDLE_FR then
                                    new_game('0'); mode <= M_DEMO;
                                end if;
                            when M_DEMO =>
                                if fire_edge = '1' then
                                    new_game('0'); mode <= M_PLAY; cheat_start;
                                elsif user = '1' then
                                    new_game('1'); mode <= M_TITLE;
                                else
                                    fire_hold <= not fcnt(4) or (a_near and not fcnt(5));
                                end if;
                            when M_OVER =>
                                -- Punkte pruefen, solange noch GAME OVER steht
                                if over_tmr = 5 and over_tab = '0' and cheated = '0' then hs_check <= '1'; end if;
                                if over_tmr = 1 then over_tab <= '1'; end if;
                                if over_tmr /= 0 then
                                    over_tmr <= over_tmr - 1;
                                elsif hs_entry = '1' then
                                    hs_inv <= '1'; hs_fire <= fire_edge;
                                    hs_step <= clamp(st, -3, 3);
                                    over_tmr <= 0;
                                elsif hs_inv_old = '1' then
                                    -- Eingabe gerade beendet: Feuer kurz sperren
                                    over_tmr <= 45;
                                elsif fire_edge = '1' then
                                    new_game('0'); mode <= M_PLAY; cheat_start;
                                elsif idle_cnt >= IDLE_FR then
                                    new_game('0'); mode <= M_DEMO;
                                end if;
                        end case;
                        eng <= E_PSHOT;

                    when E_PSHOT =>
                        -- Explosionen altern
                        for i in 0 to NX - 1 loop
                            if x_on(i) = '1' then
                                if x_t(i) >= 11 then x_on(i) <= '0'; else x_t(i) <= x_t(i) + 1; end if;
                            end if;
                        end loop;
                        -- eigene Schuesse laufen 20 Schritte je Bild in die Tiefe
                        for i in 0 to NP - 1 loop
                            if p_on(i) = '1' then
                                if p_z(i) < 28 then p_on(i) <= '0'; else p_z(i) <= p_z(i) - 20; end if;
                            end if;
                        end loop;
                        if shot_tmr /= 0 then shot_tmr <= shot_tmr - 1; end if;
                        if fire_hold = '1' and active and shot_tmr = 0 and p_on(p_next) = '0' then
                            p_on(p_next) <= '1'; p_lane(p_next) <= pl; p_z(p_next) <= Z_RIM;
                            if p_next = NP - 1 then p_next <= 0; else p_next <= p_next + 1; end if;
                            shot_tmr <= 4;
                            sound(0);
                        end if;
                        eng <= E_ENEMY; idx <= 0;
                        rim_n_acc <= 0; dbg_jkill <= '0';

                    when E_ENEMY =>
                        -- ein Gegner je Takt; nebenbei Gegner am Rand zaehlen (fuer die Zange)
                        n := rim_n_acc;
                        if e_on(idx) = '1' and e_rim(idx) = '1' then
                            if n < 2 then n := n + 1; end if;
                            rim_d_acc <= e_jdir(idx);
                        end if;
                        rim_n_acc <= n;
                        if idx = NE - 1 then
                            rim_n <= n;
                            if e_on(idx) = '1' and e_rim(idx) = '1' then rim_d <= e_jdir(idx); else rim_d <= rim_d_acc; end if;
                        end if;
                        -- nur fuer die Testbench: Netzbeben mitzaehlen
                        if quake_now = '1' or quake_one = '1' then
                            if idx = 0 then qn := 0; qk := 0; else qn := dbg_qn; qk := dbg_qk; end if;
                            if e_on(idx) = '1' then
                                qn := qn + 1;
                                if quake_now = '1' or idx = q_sel then qk := qk + 1; dbg_qrim <= e_rim(idx); end if;
                            end if;
                            dbg_qn <= qn; dbg_qk <= qk;
                        end if;
                        if e_on(idx) = '1' then
                            if quake_now = '1' or (quake_one = '1' and idx = q_sel) then
                                e_on(idx) <= '0'; add_score(e_points(e_typ(idx)));
                                explode(e_lane(idx), e_z(idx));
                            elsif active then
                                if e_rim(idx) = '0' then
                                    v := e_z(idx);
                                    if e_typ(idx) = 2 then
                                        if fcnt(0) = '1' then v := v + spd; end if;
                                    else
                                        v := v + spd;
                                    end if;
                                    if e_typ(idx) = 1 then
                                        if e_tmr(idx) >= 44 then
                                            e_tmr(idx) <= 0;
                                            if rnd(0) = '1' then w := 1; else w := -1; end if;
                                            if closed = '0' and (e_lane(idx) = 0 or e_lane(idx) = 15) then
                                                if e_lane(idx) = 0 then w := 1; else w := -1; end if;
                                            end if;
                                            e_lane(idx) <= lane_add(e_lane(idx), w, closed);
                                        else
                                            e_tmr(idx) <= e_tmr(idx) + 1;
                                        end if;
                                    end if;
                                    if v >= Z_RIM then
                                        v := Z_RIM; e_rim(idx) <= '1'; e_tmr(idx) <= 0; e_jmp(idx) <= '0';
                                        -- Zange: laeuft genau ein anderer am Rand, in die Gegenrichtung
                                        if rim_n = 1 then
                                            e_pinc(idx) <= '1'; e_jdir(idx) <= not rim_d;
                                        else
                                            e_pinc(idx) <= '0';
                                            if lane_step(e_lane(idx), pl, closed) >= 0 then e_jdir(idx) <= '1'; else e_jdir(idx) <= '0'; end if;
                                        end if;
                                        if e_typ(idx) = 2 then e_typ(idx) <= 0; end if;
                                        sound(9);
                                    end if;
                                    e_z(idx) <= v;
                                    -- Giftblase spucken
                                    if e_typ(idx) /= 2 and v >= 80 and v < 400 and g_on(g_next) = '0' and
                                       to_integer(unsigned(rnd)) < fire_th then
                                        g_on(g_next) <= '1'; g_lane(g_next) <= e_lane(idx); g_z(g_next) <= v;
                                        if g_next = NG - 1 then g_next <= 0; else g_next <= g_next + 1; end if;
                                    end if;
                                elsif e_jmp(idx) = '1' then
                                    -- am Rand im Sprung: nach JUMP_FR Bildern in der Zielbahn landen
                                    if e_tmr(idx) >= JUMP_FR - 1 then
                                        e_jmp(idx) <= '0'; e_tmr(idx) <= 0; e_lane(idx) <= e_tl(idx);
                                        if e_tl(idx) = pl then die_tmr <= DIE_FR; sound(4); end if;
                                    else
                                        e_tmr(idx) <= e_tmr(idx) + 1;
                                    end if;
                                elsif e_lane(idx) = pl then
                                    -- die Spinne ist in den kauernden Gegner gelaufen
                                    die_tmr <= DIE_FR; sound(4);
                                elsif e_tmr(idx) >= rim_int then
                                    -- kauern vorbei: Sprung in die Nachbarbahn beginnen
                                    if e_pinc(idx) = '1' then
                                        if e_jdir(idx) = '1' then w := 1; else w := -1; end if;
                                    else
                                        w := lane_step(e_lane(idx), pl, closed);
                                        if w > 0 then w := 1; else w := -1; end if;
                                    end if;
                                    -- offenes Netz: am Ende umkehren
                                    if closed = '0' and ((e_lane(idx) = 0 and w < 0) or (e_lane(idx) = 15 and w > 0)) then
                                        w := -w;
                                    end if;
                                    if w > 0 then e_jdir(idx) <= '1'; else e_jdir(idx) <= '0'; end if;
                                    e_tl(idx) <= lane_add(e_lane(idx), w, closed);
                                    e_jmp(idx) <= '1'; e_tmr(idx) <= 0;
                                else
                                    e_tmr(idx) <= e_tmr(idx) + 1;
                                end if;
                            end if;
                        end if;
                        if idx = NE - 1 then eng <= E_GIFT; else idx <= idx + 1; end if;

                    when E_GIFT =>
                        for i in 0 to NG - 1 loop
                            if g_on(i) = '1' then
                                if quake_now = '1' then
                                    g_on(i) <= '0';
                                elsif active then
                                    if g_z(i) >= Z_RIM - 8 then
                                        g_on(i) <= '0';
                                        if g_lane(i) = pl then die_tmr <= DIE_FR; sound(4); end if;
                                    else
                                        g_z(i) <= g_z(i) + 8;
                                    end if;
                                end if;
                            end if;
                        end loop;
                        eng <= E_COLL; idx <= 0;

                    when E_COLL =>
                        -- Schuss idx gegen alle Gegner und Giftblasen
                        if p_on(idx) = '1' and active then
                            hit := NE;
                            for j in NE - 1 downto 0 loop
                                if e_on(j) = '1' and (e_lane(j) = p_lane(idx) or (e_jmp(j) = '1' and e_tl(j) = p_lane(idx))) and
                                   e_z(j) + 24 > p_z(idx) and e_z(j) < p_z(idx) + 24 then
                                    hit := j;
                                end if;
                            end loop;
                            if hit /= NE and e_rim(hit) = '1' and e_jmp(hit) = '0' then
                                -- kauert gepanzert: Schuss prallt ab
                                p_on(idx) <= '0'; sound(10);
                            elsif hit /= NE then
                                p_on(idx) <= '0'; e_on(hit) <= '0';
                                if e_jmp(hit) = '1' then dbg_jkill <= '1'; end if;
                                add_score(e_points(e_typ(hit)));
                                explode(e_lane(hit), e_z(hit));
                                if e_typ(hit) = 2 then
                                    split_n <= 2; split_lane <= e_lane(hit); split_z <= e_z(hit);
                                    sound(2);
                                else
                                    sound(1);
                                end if;
                            else
                                for j in 0 to NG - 1 loop
                                    if g_on(j) = '1' and g_lane(j) = p_lane(idx) and
                                       g_z(j) + 24 > p_z(idx) and g_z(j) < p_z(idx) + 24 then
                                        g_on(j) <= '0'; p_on(idx) <= '0'; add_score(25); sound(3);
                                    end if;
                                end loop;
                            end if;
                        end if;
                        if idx = NP - 1 then
                            eng <= E_FREE; idx <= 0;
                            -- neuer Gegner faellig?
                            spawn_req <= '0';
                            if active and to_spawn /= 0 then
                                if spawn_tmr = 0 then
                                    spawn_req <= '1';
                                else
                                    spawn_tmr <= spawn_tmr - 1;
                                end if;
                            end if;
                        else
                            idx <= idx + 1;
                        end if;

                    when E_FREE =>
                        -- freie Plaetze: erst die zwei Kaefer aus einem Kokon, dann ein neuer Gegner
                        if e_on(idx) = '0' then
                            if split_n /= 0 then
                                e_on(idx) <= '1'; e_typ(idx) <= 0; e_rim(idx) <= '0'; e_tmr(idx) <= 0; e_jmp(idx) <= '0';
                                e_z(idx) <= split_z;
                                if split_n = 2 then w := -1; else w := 1; end if;
                                e_lane(idx) <= lane_add(split_lane, w, closed);
                                split_n <= split_n - 1;
                            elsif spawn_req = '1' then
                                spawn_req <= '0';
                                e_on(idx) <= '1'; e_rim(idx) <= '0'; e_tmr(idx) <= 0; e_jmp(idx) <= '0';
                                e_z(idx) <= 0;
                                e_lane(idx) <= to_integer(unsigned(rnd(3 downto 0)));
                                v := to_integer(unsigned(rnd(9 downto 8)));
                                if wave >= 3 and v = 3 then e_typ(idx) <= 2;
                                elsif wave >= 2 and v >= 2 then e_typ(idx) <= 1;
                                else e_typ(idx) <= 0; end if;
                                to_spawn <= to_spawn - 1;
                                spawn_tmr <= sp_int;
                            end if;
                        end if;
                        if idx = NE - 1 then
                            eng <= E_AUTO; idx <= 0; a_prio <= -1; a_near <= '0';
                            q_rim <= NE; q_web <= NE; rim_mask_acc <= (others => '0');
                            split_n <= 0;
                        else
                            idx <= idx + 1;
                        end if;

                    when E_AUTO =>
                        -- Ziel der Vorfuehrung: der vorderste Gegner im Netz. Ein Gegner am
                        -- Rand direkt daneben (a_near): stehen bleiben und schiessen, er wird
                        -- im Sprung getroffen. Dazu die belegten Randbahnen (rim_mask) und das
                        -- Opfer fuer das zweite Netzbeben (q_sel: am Rand, sonst der vorderste).
                        if e_on(idx) = '1' then
                            w := lane_step(pl, e_lane(idx), closed);
                            if e_rim(idx) = '1' then
                                if abs w <= 1 then a_near <= '1'; end if;
                                if q_rim = NE then q_rim <= idx; end if;
                            else
                                pr := e_z(idx);
                                if pr > a_prio then a_prio <= pr; a_lane <= e_lane(idx); q_web <= idx; end if;
                            end if;
                        end if;
                        if idx = NE - 1 then
                            eng <= E_AUTO2;
                            for i in 0 to NE - 1 loop
                                if e_on(i) = '1' and e_rim(i) = '1' then
                                    if e_jmp(i) = '1' then
                                        rim_mask_acc(e_tl(i)) <= '1';
                                    else
                                        rim_mask_acc(e_lane(i)) <= '1';
                                    end if;
                                end if;
                            end loop;
                        else
                            idx <= idx + 1;
                        end if;

                    when E_AUTO2 =>
                        rim_mask <= rim_mask_acc;
                        if q_rim /= NE then q_sel <= q_rim; else q_sel <= q_web; end if;
                        if a_near = '1' and mode = M_DEMO then
                            -- Gegner am Rand daneben: stehen bleiben
                            auto_tl <= pl;
                        elsif auto_tmr = 0 then
                            if unsigned(rnd(7 downto 0)) < 80 then
                                auto_tl <= to_integer(unsigned(rnd(3 downto 0)));
                            elsif a_prio >= 0 then
                                auto_tl <= a_lane;
                            end if;
                        end if;
                        eng <= E_WAVE;

                    when E_WAVE =>
                        eng <= E_BCD;
                        -- Extraleben
                        if over = '0' and score >= next_life then
                            next_life <= next_life + 10000;
                            if lives < 7 then lives <= lives + 1; end if;
                            sound(8);
                        end if;
                        if ready_tmr /= 0 then ready_tmr <= ready_tmr - 1; end if;
                        if over = '0' and die_tmr /= 0 then
                            die_tmr <= die_tmr - 1;
                            if die_tmr = 1 then
                                -- gepanzerte Gegner fallen zurueck in die Mitte und verlieren den Panzer
                                for i in 0 to NE - 1 loop
                                    if e_rim(i) = '1' then
                                        e_rim(i) <= '0'; e_jmp(i) <= '0'; e_tmr(i) <= 0; e_z(i) <= 0;
                                    end if;
                                end loop;
                                p_on <= (others => '0'); g_on <= (others => '0'); x_on <= (others => '0');
                                spawn_tmr <= 40;
                                if lives <= 1 then
                                    lives <= 0;
                                    over <= '1'; sound(7);
                                    if mode = M_DEMO then
                                        new_game('1'); mode <= M_TITLE; idle_cnt <= 0;
                                    else
                                        mode <= M_OVER; over_tmr <= 180; over_tab <= '0';
                                    end if;
                                else
                                    lives <= lives - 1;
                                    ready_tmr <= MSG_FR;
                                end if;
                            end if;
                        elsif skip_req = '1' and over = '0' and mode = M_PLAY then
                            -- Cheat: naechste Welle
                            skip_req <= '0'; cheated <= '1';
                            clear_objects;
                            clear_tmr <= 1; sound(6);
                        elsif over = '0' and clear_tmr /= 0 then
                            clear_tmr <= clear_tmr - 1;
                            if clear_tmr = 1 then
                                if wave < 99 then wave <= wave + 1; setup_wave(wave + 1); end if;
                                clear_objects;
                                ready_tmr <= 40;
                            end if;
                        elsif active and to_spawn = 0 and (e_on and not e_rim) = (e_on'range => '0') then
                            -- Welle geschafft: im Netz ist keiner mehr, die am Rand verschwinden
                            clear_tmr <= MSG_FR;
                            add_score(clamp(250 * wave, 0, 9999));
                            sound(6);
                        end if;
                        bcd_sh <= (others => '0');
                        bcd_sh(19 downto 0) <= to_unsigned(score, 20);
                        bcd_cnt <= 20;

                    when E_BCD =>
                        if bcd_cnt = 0 then
                            for d in 0 to 5 loop
                                score_bcd(d) <= to_integer(bcd_sh(23 + 4 * d downto 20 + 4 * d));
                            end loop;
                            eng <= E_DONE;
                        else
                            sh44 := bcd_sh;
                            for d in 0 to 5 loop
                                if sh44(23 + 4 * d downto 20 + 4 * d) >= 5 then
                                    sh44(23 + 4 * d downto 20 + 4 * d) := sh44(23 + 4 * d downto 20 + 4 * d) + 3;
                                end if;
                            end loop;
                            bcd_sh <= sh44(42 downto 0) & '0';
                            bcd_cnt <= bcd_cnt - 1;
                        end if;

                    when E_DONE =>
                        eng <= E_IDLE;
                end case;
            end if;

            if snd_on then
                snd_start <= '1'; snd_id <= s_id;
            end if;
        end if;
    end process;

    -- nur fuer die Testbench: gepanzerter Gegner in der Bahn der Spinne
    -- (wird nirgends benutzt und faellt in der Synthese weg)
    G_ATPL: for i in 0 to NE - 1 generate
        e_atpl(i) <= '1' when e_on(i) = '1' and e_rim(i) = '1' and e_jmp(i) = '0' and e_lane(i) = pl else '0';
    end generate;

    LED1 <= hb;
    LED2 <= '1' when act_cnt /= 0 else '0';
    LED3 <= drv_det(0) or drv_det(1);
    LED4 <= not locked;

    ------------------------------------------------------------------
    -- Texte
    ------------------------------------------------------------------
    -- Titelbild und Bestenliste wechseln sich ab, bis die Vorfuehrung beginnt
    hs_show <= '1' when (mode = M_TITLE and idle_cnt >= IDLE_FR / 2 and sec_cred = '0') or (mode = M_OVER and over_tab = '1') else '0';

    msg_big   <= 0 when hs_show = '1' or sec_cred = '1' else
                 12 when mode = M_TITLE else
                 1 when mode = M_OVER else
                 10 when clear_tmr /= 0 else
                 11 when ready_tmr /= 0 and over = '0' and mode = M_PLAY else 0;
    msg_small <= 0 when sec_cred = '1' else
                 2 when hb = '1' and (mode = M_TITLE or mode = M_DEMO or (mode = M_OVER and over_tmr = 0 and hs_entry = '0')) else 0;

    I_TEXT: entity work.TEXT_OVERLAY
        port map(clk => clk, hcnt => hcnt, vcnt => vcnt, msg_big => msg_big, msg_small => msg_small,
                 pix => txt_pix, box => txt_box);

    G_HSS: for i in 0 to 5 generate
        hs_score(4 * i + 3 downto 4 * i) <= std_logic_vector(to_unsigned(score_bcd(i), 4));
    end generate;

    I_HISCORE: entity work.HISCORE
        generic map(FILE_NAME => "SPINNENNHIG", TITLE => "SPINNENNETZ", ENTRY_SEC => 2 * IDLE_SEC, PWR_WAIT => SD_PWR_WAIT)
        port map(clk => clk, rst => rst, hcnt => hcnt, vcnt => vcnt, score => hs_score, check => hs_check,
                 entry => hs_entry, in_v => hs_inv, step => hs_step, fire => hs_fire, show => hs_show,
                 pix => hs_pix, hl => hs_hl, box => hs_box, col => hs_col, egg => hs_egg,
                 SD_CDn => SDC1_CDn, SD_WP => SDC1_WP, SD_PWRn => SDC1_PWRn, SD_CSn => SDC1_CSn,
                 SD_CLK => SDC1_CLK, SD_MOSI => SDC1_MOSI, SD_MISO => SDC1_MISO);

    ------------------------------------------------------------------
    -- Cheats und Danksagung
    ------------------------------------------------------------------
    en_code <= '1' when mode = M_TITLE or mode = M_DEMO else '0';
    en_skip <= '1' when mode = M_PLAY else '0';
    en_cred <= '1' when mode = M_TITLE else '0';

    I_SECRETS: entity work.SECRETS
        port map(clk => clk, rst => rst, tick => frame_tick, keys => keys,
                 up => j_up, down => j_down, left => j_left, right => j_right,
                 en_code => en_code, en_skip => en_skip, en_credits => en_cred,
                 armed => sec_armed, skip => sec_skip, credits => sec_cred);

    I_CREDITS: entity work.CREDITS
        port map(clk => clk, hcnt => hcnt, vcnt => vcnt, show => sec_cred,
                 pix => cr_pix, hl => cr_hl, box => cr_box);

    ------------------------------------------------------------------
    -- Zeichnen: Ablauf je Bild
    --   frame_tick: fertiges Bild zeigen (Puffer tauschen), den anderen
    --   Puffer loeschen, dann alle Objekte als Linien zeichnen.
    -- Ist das Zeichnen beim naechsten frame_tick nicht fertig, bleibt das
    -- alte Bild noch ein Bild lang stehen.
    ------------------------------------------------------------------
    P_DRAW: process(clk)
        variable sv    : seg_t;
        variable qa, qb, da, db : integer range -64 to 127;
        variable spider_vis : boolean;
        variable wcol  : std_logic_vector(1 downto 0);
        variable k     : integer range 0 to 16;
        type hop_t is array (0 to 7) of integer range 0 to 7;
        constant JUMP_HOP : hop_t := (0, 2, 3, 4, 4, 3, 2, 1);

        function fix_q(q : integer; cl : std_logic) return integer is
        begin
            if cl = '1' then
                if q < 0 then return q + 64; elsif q >= 64 then return q - 64; else return q; end if;
            else
                return clamp(q, 0, 64);
            end if;
        end function;
    begin
        if rising_edge(clk) then
            ln_start <= '0';
            vin_v <= '0';
            spider_vis := (mode = M_PLAY or mode = M_DEMO) and over = '0';
            if quake_tmr /= 0 and quake_tmr mod 4 < 2 then wcol := "11"; else wcol := "01"; end if;

            if dstate /= D_IDLE and draw_cyc /= 1048575 then draw_cyc <= draw_cyc + 1; end if;

            if rst = '1' then
                dstate <= D_IDLE;
            else
                if frame_tick = '1' then
                    if dstate = D_IDLE then
                        buf_draw <= not buf_draw;
                        dstate <= D_CLEAR; clr_cnt <= 0; draw_cyc <= 0;
                    elsif draw_skip /= 65535 then
                        draw_skip <= draw_skip + 1;
                    end if;
                end if;

                case dstate is
                    when D_IDLE =>
                        null;

                    when D_CLEAR =>
                        if clr_cnt = FB_WORDS - 1 then
                            dstate <= D_OBJ; oph <= O_SPOKE; oi <= 0;
                        else
                            clr_cnt <= clr_cnt + 1;
                        end if;

                    when D_OBJ =>
                        -- naechstes vorhandenes Objekt suchen (ein Takt je Platz)
                        li <= 0; o_t <= 1; o_d <= 0;
                        dstate <= D_GEN;
                        case oph is
                            when O_SPOKE =>
                                o_shape <= O_SPOKE_S; o_q <= 4 * oi;
                                k := oi;
                                if spider_vis and (k = pl or (k = pl + 1) or (closed = '1' and k = 0 and pl = 15)) then
                                    o_col <= "11";
                                else
                                    o_col <= wcol;
                                end if;
                                if (closed = '1' and oi = 15) or oi = 16 then oph <= O_RING; oi <= 0; else oi <= oi + 1; end if;
                            when O_RING =>
                                o_shape <= O_RING_S; o_q <= 4 * oi; o_col <= wcol;
                                if oi = 15 then oph <= O_SPIDER; oi <= 0; else oi <= oi + 1; end if;
                            when O_SPIDER =>
                                o_q <= 4 * pl; o_d <= 63; o_col <= "11";
                                if spider_vis and die_tmr = 0 then
                                    o_shape <= O_SPI_S;
                                elsif spider_vis and die_tmr > DIE_FR - 48 then
                                    o_shape <= O_DEATH_S; o_t <= 1 + (DIE_FR - die_tmr) / 8;
                                else
                                    dstate <= D_OBJ;
                                end if;
                                oph <= O_PSHOT; oi <= 0;
                            when O_PSHOT =>
                                o_shape <= O_SHOT_S; o_q <= 4 * p_lane(oi); o_d <= p_z(oi) / 8; o_col <= "11";
                                if p_on(oi) = '0' then dstate <= D_OBJ; end if;
                                if oi = NP - 1 then oph <= O_ENEMY; oi <= 0; else oi <= oi + 1; end if;
                            when O_ENEMY =>
                                o_shape <= O_ENE_S + e_typ(oi); o_col <= "10";
                                o_q <= 4 * e_lane(oi); o_d <= e_z(oi) / 8;
                                if e_rim(oi) = '1' and e_jmp(oi) = '1' then
                                    -- im Sprung: Zwischenstellung, dabei etwas vom Netz abheben
                                    if e_jdir(oi) = '1' then o_q <= 4 * e_lane(oi) + e_tmr(oi) / 2;
                                    else o_q <= 4 * e_lane(oi) - e_tmr(oi) / 2; end if;
                                    o_d <= e_z(oi) / 8 + JUMP_HOP(e_tmr(oi) mod 8);
                                end if;
                                if e_on(oi) = '0' then dstate <= D_OBJ; end if;
                                if oi = NE - 1 then oph <= O_ARMOR; oi <= 0; else oi <= oi + 1; end if;
                            when O_ARMOR =>
                                -- gelber Rahmen um gepanzerte Gegner am Rand
                                o_shape <= O_ARMOR_S; o_q <= 4 * e_lane(oi); o_d <= e_z(oi) / 8; o_col <= "11";
                                if e_on(oi) = '0' or e_rim(oi) = '0' or e_jmp(oi) = '1' then dstate <= D_OBJ; end if;
                                if oi = NE - 1 then oph <= O_GIFT; oi <= 0; else oi <= oi + 1; end if;
                            when O_GIFT =>
                                o_shape <= O_GIFT_S; o_q <= 4 * g_lane(oi); o_d <= g_z(oi) / 8; o_col <= "10";
                                if g_on(oi) = '0' then dstate <= D_OBJ; end if;
                                if oi = NG - 1 then oph <= O_EXPL; oi <= 0; else oi <= oi + 1; end if;
                            when O_EXPL =>
                                o_shape <= O_EXPL_S; o_q <= 4 * x_lane(oi); o_d <= x_d(oi); o_col <= "11";
                                o_t <= 1 + x_t(oi) / 3;
                                if x_on(oi) = '0' then dstate <= D_OBJ; end if;
                                if oi = NX - 1 then oph <= O_END; oi <= 0; else oi <= oi + 1; end if;
                            when O_END =>
                                dstate <= D_FIN;
                        end case;

                    when D_GEN =>
                        sv := SEGS(OBJ_FIRST(o_shape) + li);
                        qa := o_q + sv.q0; da := o_d + sv.d0;
                        if o_shape = O_EXPL_S or o_shape = O_DEATH_S then
                            qb := qa + (sv.q1 * o_t) / 2; db := da + sv.d1 * o_t;
                        else
                            qb := o_q + sv.q1; db := o_d + sv.d1;
                        end if;
                        va_q <= fix_q(qa, closed); va_d <= clamp(da, 0, 71);
                        vb_q <= fix_q(qb, closed); vb_d <= clamp(db, 0, 71);
                        dstate <= D_VA;

                    when D_VA =>
                        vin_v <= '1'; vin_tag <= '0'; vin_q <= va_q; vin_d <= va_d;
                        dstate <= D_VB;

                    when D_VB =>
                        vin_v <= '1'; vin_tag <= '1'; vin_q <= vb_q; vin_d <= vb_d;
                        dstate <= D_WAIT; got_a <= '0';

                    when D_WAIT =>
                        if v4_v = '1' then
                            if v4_tag = '0' then
                                ln_x0 <= v4_x; ln_y0 <= v4_y; got_a <= '1';
                            else
                                ln_x1 <= v4_x; ln_y1 <= v4_y;
                                dstate <= D_PEND;
                            end if;
                        end if;

                    when D_PEND =>
                        if ld_busy = '0' and ln_start = '0' then
                            ln_start <= '1'; ln_col <= o_col;
                            if li = OBJ_NUM(o_shape) - 1 then
                                dstate <= D_OBJ;
                            else
                                li <= li + 1; dstate <= D_GEN;
                            end if;
                        end if;

                    when D_FIN =>
                        if ld_busy = '0' and ln_start = '0' and pt_v = '0' then
                            dstate <= D_IDLE;
                            draw_last <= draw_cyc;
                            if draw_cyc > draw_max then draw_max <= draw_cyc; end if;
                        end if;
                end case;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Eckpunkt-Rechenwerk: (Viertelbahn q, Tiefe d) -> Bildpunkt (x, y)
    ------------------------------------------------------------------
    P_VERT: process(clk)
        variable xs, ys : signed(19 downto 0);
    begin
        if rising_edge(clk) then
            v1_v <= vin_v; v1_tag <= vin_tag;
            v1_a <= sh * 65 + vin_q;
            v1_t <= TDEP(vin_d);

            v2_v <= v1_v; v2_tag <= v1_tag;
            v2_rx <= QX_ROM(v1_a);
            v2_ry <= QY_ROM(v1_a);
            v2_t <= v1_t;

            v3_v <= v2_v; v3_tag <= v2_tag;
            v3_mx <= v2_rx * v2_t;
            v3_my <= v2_ry * v2_t;

            v4_v <= v3_v; v4_tag <= v3_tag;
            xs := shift_right(to_signed(v3_mx, 20), 8);
            ys := shift_right(to_signed(v3_my, 20), 8);
            v4_x <= clamp(SH_CX(sh) + to_integer(xs), 0, 639);
            v4_y <= clamp(SH_CY(sh) + to_integer(ys), 0, 479);
        end if;
    end process;

    ------------------------------------------------------------------
    -- Linienzeichner (Bresenham), ein Bildpunkt je Takt
    ------------------------------------------------------------------
    P_LINE: process(clk)
        variable e2, nerr : integer range -4096 to 4095;
        variable adx, ady : integer range 0 to 1023;
    begin
        if rising_edge(clk) then
            pt_v <= '0';
            if rst = '1' then
                ld_busy <= '0';
            elsif ld_busy = '0' then
                if ln_start = '1' then
                    adx := abs (ln_x1 - ln_x0); ady := abs (ln_y1 - ln_y0);
                    ld_x <= ln_x0; ld_y <= ln_y0; ld_xe <= ln_x1; ld_ye <= ln_y1;
                    ld_dx <= adx; ld_dy <= -ady; ld_err <= adx - ady;
                    if ln_x1 < ln_x0 then ld_sx <= '1'; else ld_sx <= '0'; end if;
                    if ln_y1 < ln_y0 then ld_sy <= '1'; else ld_sy <= '0'; end if;
                    ld_col <= ln_col;
                    ld_busy <= '1';
                end if;
            else
                pt_v <= '1'; pt_x <= ld_x; pt_y <= ld_y; pt_col <= ld_col;
                if ld_x = ld_xe and ld_y = ld_ye then
                    ld_busy <= '0';
                else
                    e2 := 2 * ld_err; nerr := ld_err;
                    if e2 >= ld_dy then
                        nerr := nerr + ld_dy;
                        if ld_sx = '1' then ld_x <= ld_x - 1; else ld_x <= ld_x + 1; end if;
                    end if;
                    if e2 <= ld_dx then
                        nerr := nerr + ld_dx;
                        if ld_sy = '1' then ld_y <= ld_y - 1; else ld_y <= ld_y + 1; end if;
                    end if;
                    ld_err <= nerr;
                end if;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Schreibseite des Bildspeichers: Loeschen oder ein Bildpunkt
    ------------------------------------------------------------------
    P_WR: process(clk)
        variable off : integer range 0 to FB_WORDS;
        variable xu  : unsigned(9 downto 0);
    begin
        if rising_edge(clk) then
            if buf_draw = '1' then off := FB_WORDS; else off := 0; end if;
            wr_we <= (others => '0');
            if dstate = D_CLEAR then
                wr_addr <= off + clr_cnt;
                wr_we <= (others => '1');
                wr_d <= "00";
            elsif pt_v = '1' then
                xu := to_unsigned(pt_x, 10);
                wr_addr <= off + pt_y * 40 + to_integer(xu(9 downto 4));
                wr_we(to_integer(xu(3 downto 0))) <= '1';
                wr_d <= pt_col;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- Leseseite: Adresse zwei Bildpunkte voraus, dann liegt fb_q genau
    -- beim passenden hcnt an
    ------------------------------------------------------------------
    P_FBRD: process(clk)
        variable hn  : integer range 0 to 1023;
        variable vn  : integer range 0 to 1023;
        variable off : integer range 0 to FB_WORDS;
        variable hu  : unsigned(9 downto 0);
    begin
        if rising_edge(clk) then
            hn := hcnt + 2; vn := vcnt;
            if hn >= H_TOTAL then
                hn := hn - H_TOTAL;
                if vcnt = V_TOTAL - 1 then vn := 0; else vn := vcnt + 1; end if;
            end if;
            if buf_draw = '1' then off := 0; else off := FB_WORDS; end if;  -- der andere Puffer
            hu := to_unsigned(hn, 10);
            if hn < H_VIS and vn < V_VIS then
                rd_addr <= off + vn * 40 + to_integer(hu(9 downto 4));
            end if;
        end if;
    end process;

    -- Jede Bank besteht aus zehn Teilen zu 4096 Worten (je ein M9K), damit
    -- Quartus die 38400 Worte nicht auf 65536 aufrundet.
    wr_au <= to_unsigned(wr_addr, 16);
    rd_au <= to_unsigned(rd_addr, 16);

    G_FB: for b in 0 to 15 generate
        type chq_t is array (0 to 9) of std_logic_vector(1 downto 0);
        signal q    : chq_t;
        signal ch_r : integer range 0 to 15 := 0;
    begin
        G_CH: for c in 0 to 9 generate
            type chunk_t is array (0 to 4095) of std_logic_vector(1 downto 0);
            signal ram : chunk_t := (others => "00");
        begin
            P_CHUNK: process(clk)
            begin
                if rising_edge(clk) then
                    if wr_we(b) = '1' and to_integer(wr_au(15 downto 12)) = c then
                        ram(to_integer(wr_au(11 downto 0))) <= wr_d;
                    end if;
                    q(c) <= ram(to_integer(rd_au(11 downto 0)));
                end if;
            end process;
        end generate;

        P_SEL: process(clk)
        begin
            if rising_edge(clk) then
                ch_r <= to_integer(rd_au(15 downto 12));
            end if;
        end process;
        fb_q(b) <= q(ch_r) when ch_r <= 9 else "00";
    end generate;

    ------------------------------------------------------------------
    -- Bildaufbau in zwei Registerstufen
    ------------------------------------------------------------------
    P_PIXEL: process(clk)
        variable x, y        : integer range 0 to 1023;
        variable hu          : unsigned(9 downto 0);
        variable pal         : integer range 0 to 7;
        variable rr, gg, bb  : std_logic_vector(7 downto 0);
        variable c           : std_logic_vector(23 downto 0);
        variable ax          : integer;
    begin
        if rising_edge(clk) then
            ---------------- Stufe 1 ----------------
            x := hcnt; y := vcnt;
            hu := to_unsigned(x, 10);
            if hcnt < H_VIS and vcnt < V_VIS then
                s1_fb <= to_integer(unsigned(fb_q(to_integer(hu(3 downto 0)))));
            else
                s1_fb <= 0;
            end if;

            -- Anzeige oben: Punkte links, Welle in der Mitte, Leben rechts
            s1_hud <= y < 16;
            s1_dig <= false;
            if y >= 2 and y < 14 then
                for i in 0 to 5 loop
                    if digit_on(score_bcd(5 - i), x - (8 + i * 11), y - 2, 8, 12, 2) then s1_dig <= true; end if;
                end loop;
                if digit_on(wave / 10, x - 306, y - 2, 8, 12, 2) or digit_on(wave mod 10, x - 317, y - 2, 8, 12, 2) then
                    s1_dig <= true;
                end if;
            end if;
            -- Netzbeben noch frei: je Einsatz eine kleine Raute neben der Welle
            ax := abs (x - 339) + abs (y - 8);
            s1_qk <= quake_n >= 1 and over = '0' and ax <= 5 and ax >= 3;
            ax := abs (x - 351) + abs (y - 8);
            if quake_n = 2 and over = '0' and ax <= 5 and ax >= 3 then s1_qk <= true; end if;
            s1_life <= false;
            for i in 0 to 6 loop
                if i < lives and over = '0' and y >= 3 and y < 14 then
                    ax := abs (x - (625 - i * 14)) + abs (y - 8);
                    if ax <= 5 then s1_life <= true; end if;
                end if;
            end loop;

            s1_bg_b <= to_unsigned(6 + y / 32, 8);
            s1_txt  <= txt_pix = '1' or hs_pix = '1' or cr_pix = '1';
            if hs_pix = '1' then s1_col <= hs_col;
            elsif cr_pix = '1' and cr_hl = '1' then s1_col <= x"FFD040";
            else s1_col <= x"FFFFFF"; end if;
            s1_tbox <= txt_box = '1' or hs_box = '1' or cr_box = '1';
            s1_de   <= hcnt < H_VIS and vcnt < V_VIS;
            if hcnt >= H_VIS + H_FP and hcnt < H_VIS + H_FP + H_SYNC then s1_hs <= '0'; else s1_hs <= '1'; end if;
            if vcnt >= V_VIS + V_FP and vcnt < V_VIS + V_FP + V_SYNC then s1_vs <= '0'; else s1_vs <= '1'; end if;

            ---------------- Stufe 2 ----------------
            pal := (wave - 1) mod 8;
            case s1_fb is
                when 1 => c := WEB_C(pal);
                when 2 => c := ENE_C(pal);
                when 3 => c := SPI_C;
                when others => c := x"000000"; c(7 downto 0) := std_logic_vector(s1_bg_b); c(15 downto 8) := x"02";
            end case;
            rr := c(23 downto 16); gg := c(15 downto 8); bb := c(7 downto 0);
            if s1_hud then rr := x"00"; gg := x"00"; bb := x"00"; end if;
            if s1_dig then
                rr := x"E0"; gg := x"E0"; bb := x"F0";
                if cheated = '1' then gg := x"90"; bb := x"30"; end if; -- zaehlt nicht
            end if;
            if s1_life or s1_qk then rr := SPI_C(23 downto 16); gg := SPI_C(15 downto 8); bb := SPI_C(7 downto 0); end if;
            if s1_tbox then
                rr := "00" & rr(7 downto 2); gg := "00" & gg(7 downto 2); bb := "00" & bb(7 downto 2);
            end if;
            if s1_txt then rr := s1_col(23 downto 16); gg := s1_col(15 downto 8); bb := s1_col(7 downto 0); end if;
            if not s1_de then rr := x"00"; gg := x"00"; bb := x"00"; end if;

            if HDMI_FORMAT then
                V_R <= "00" & rr; V_G <= "00" & gg;
                if s1_de then V_B <= "10" & bb; else V_B <= "00" & bb; end if;
            else
                V_R <= rr & "00"; V_G <= gg & "00"; V_B <= bb & "00";
            end if;
            V_HSYNC <= s1_hs;
            V_VSYNC <= s1_vs;
        end if;
    end process;

end architecture rtl;
