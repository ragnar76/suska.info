// Start-ROM, 16 KB, zwei Leseseiten. Inhalt: boot.hex aus sw/build.sh.
module boot_rom (
  input  wire        clk,
  input  wire [11:0] a_adr, b_adr,
  output reg  [31:0] a_q, b_q
);
  reg [31:0] rom [0:4095];
  initial $readmemh("boot.hex", rom);
  always @(posedge clk) a_q <= rom[a_adr];
  always @(posedge clk) b_q <= rom[b_adr];
endmodule
