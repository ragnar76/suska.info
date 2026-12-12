------------------------------------------------------------------------
-- Grenzflug: gemeinsame Typen und Grafiken
------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package gf_pkg is
    subtype wx_t is unsigned(10 downto 0);            -- Weltkoordinate x, 0..2047, laeuft um
    type wx_arr_t is array (natural range <>) of wx_t;

    -- Abstand a - b in der umlaufenden Welt, -1024..1023
    function wdiff(a, b : wx_t) return integer;

    -- Grafiken, Bit links = linkes Pixel
    type ship_rom_t is array (0 to 9) of std_logic_vector(23 downto 0);
    constant SHIP_BMP : ship_rom_t := (
        "000111000000000000000000",
        "001111110000000000000000",
        "001111111110000000000000",
        "011111111111111110000000",
        "111111111111111111111100",
        "111111111111111111111111",
        "011111111111111111110000",
        "001111111111100000000000",
        "000111110000000000000000",
        "000011000000000000000000");

    type en_rom_t is array (0 to 9) of std_logic_vector(11 downto 0);
    -- Greifer: Kapsel mit Greifarmen
    constant GRF_BMP : en_rom_t := (
        "000111111000",
        "001111111100",
        "011011110110",
        "011111111110",
        "001111111100",
        "000111111000",
        "001010010100",
        "010010010010",
        "100010010001",
        "100000000001");
    -- Jaeger: Stern mit Zacken
    constant JAG_BMP : en_rom_t := (
        "100001100001",
        "010011110010",
        "001111111100",
        "011101101110",
        "111111111111",
        "011111111110",
        "001111111100",
        "010011110010",
        "100001100001",
        "000000000000");

    type col_rom_t is array (0 to 8) of std_logic_vector(4 downto 0);
    -- Siedler: kleine Figur
    constant COL_BMP : col_rom_t := (
        "01110",
        "01110",
        "00100",
        "11111",
        "10101",
        "00100",
        "01010",
        "01010",
        "11011");

    -- Gebirge: Hoehe der Kammlinie (Bildzeile) alle 32 Pixel, 64 Stuetzstellen
    type terr_rom_t is array (0 to 63) of integer range 0 to 511;
    constant TERRAIN : terr_rom_t := (
        440, 420, 400, 392, 410, 430, 446, 438, 414, 388, 372, 380, 402, 426, 444, 452,
        436, 412, 396, 404, 424, 442, 450, 432, 406, 384, 366, 378, 398, 418, 440, 454,
        446, 428, 410, 396, 384, 394, 416, 436, 448, 440, 420, 398, 380, 370, 386, 408,
        430, 446, 452, 438, 418, 402, 390, 400, 422, 442, 454, 448, 430, 414, 420, 432);
end package;

package body gf_pkg is
    function wdiff(a, b : wx_t) return integer is
    begin
        return to_integer(signed(a - b));
    end function;
end package body;
