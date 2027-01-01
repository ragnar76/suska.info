// Huelle um VexRiscv mit klein geschriebenen Namen, damit Quartus (VHDL)
// und Verilator (ueber ghdl --synth) dieselbe Instanz benutzen koennen.
module cpu_wrap (
  input  wire        clk, reset, irq,
  output wire        i_stb, output wire [29:0] i_adr, output wire [2:0] i_cti,
  input  wire        i_ack, input  wire [31:0] i_dat,
  output wire        d_stb, output wire        d_we,
  output wire [29:0] d_adr, output wire [2:0]  d_cti, output wire [3:0] d_sel,
  output wire [31:0] d_wdat, input wire d_ack, input wire [31:0] d_dat
);
  wire icyc, istb, dcyc, dstb;
  assign i_stb = icyc & istb;
  assign d_stb = dcyc & dstb;
  VexRiscv cpu (
    .externalResetVector(32'h00000000), .timerInterrupt(irq), .softwareInterrupt(1'b0), .externalInterruptArray(32'h0),
    .iBusWishbone_CYC(icyc), .iBusWishbone_STB(istb), .iBusWishbone_ACK(i_ack), .iBusWishbone_WE(), .iBusWishbone_ADR(i_adr),
    .iBusWishbone_DAT_MISO(i_dat), .iBusWishbone_DAT_MOSI(), .iBusWishbone_SEL(), .iBusWishbone_ERR(1'b0), .iBusWishbone_CTI(i_cti), .iBusWishbone_BTE(),
    .dBusWishbone_CYC(dcyc), .dBusWishbone_STB(dstb), .dBusWishbone_ACK(d_ack), .dBusWishbone_WE(d_we), .dBusWishbone_ADR(d_adr),
    .dBusWishbone_DAT_MISO(d_dat), .dBusWishbone_DAT_MOSI(d_wdat), .dBusWishbone_SEL(d_sel), .dBusWishbone_ERR(1'b0), .dBusWishbone_CTI(d_cti), .dBusWishbone_BTE(),
    .clk(clk), .reset(reset));
endmodule
