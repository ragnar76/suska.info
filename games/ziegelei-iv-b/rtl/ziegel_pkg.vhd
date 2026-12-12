-- Gemeinsame Typen fuer Ziegelei (auch von der Testbench benutzt)
package ziegel_pkg is
    type bcd4_t is array (0 to 3) of integer range 0 to 9; -- Punkte, Ziffer 0 = Einer
end package ziegel_pkg;
