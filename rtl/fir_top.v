`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// fir_top : N-tap FIR filter built from one MAC core, for implementation.
//     y[n] = h[0]*x[n] + h[1]*x[n-1] + ... + h[N-1]*x[n-N+1]
// - One input sample per clock cycle (x_valid), one output per cycle.
// - The coefficients are held in registers and can be changed at run time
//   through h_we / h_addr / h_data (one coefficient per cycle).
// - Samples and coefficients are signed K-bit values (two's complement); the
//   output is the full-precision signed sum (2K + log2(N) bits).
// - CORE 0: conventional MAC (DSP blocks, or LUT multipliers with the
//   synthesis option -max_dsp 0).  CORE 2: bit-level table MAC with group
//   size G (G = 3, PIPE = 1 is the proposed G3P).
// Every input passes through a register first, so all timing paths are
// register to register (as in pe_wrap).
// Latency from x_in to y: 1 (input register) + 1 (window) + core latency
// (2, or 3 with PIPE = 1) + 0 = 4 or 5 cycles.
// -----------------------------------------------------------------------------
module fir_top #(
    parameter N    = 16,
    parameter K    = 8,
    parameter CORE = 2,
    parameter G    = 3,
    parameter PIPE = 1
) (
    input  wire                        clk,
    input  wire                        rst,
    input  wire                        x_valid,
    input  wire [K-1:0]                x_in,
    input  wire                        h_we,
    input  wire [$clog2(N)-1:0]        h_addr,
    input  wire [K-1:0]                h_data,
    output wire                        y_valid,
    output wire [2*K+$clog2(N)-1:0]    y
);
    localparam W = 2*K + $clog2(N);

    // input registers
    reg               rst_r, xv_r, hwe_r;
    reg [K-1:0]       x_r, hd_r;
    reg [$clog2(N)-1:0] ha_r;
    always @(posedge clk) begin
        rst_r <= rst;  xv_r <= x_valid; x_r <= x_in;
        hwe_r <= h_we; ha_r <= h_addr;  hd_r <= h_data;
    end

    // sample window: element m of win holds x[n-m]
    reg [N*K-1:0] win;
    reg           win_v;
    // coefficient registers: element m of h holds h[m]
    reg [N*K-1:0] h;
    always @(posedge clk) begin
        if (rst_r) begin
            win <= 0; win_v <= 1'b0;
        end else begin
            win_v <= xv_r;
            if (xv_r) win <= {win[(N-1)*K-1:0], x_r};
        end
        if (hwe_r) h[ha_r*K +: K] <= hd_r;
    end

    generate
        if (CORE == 0) begin : g_conv
            mac_conv #(.N(N), .K(K), .SIGNED(1), .PIPE(PIPE)) u_core (
                .clk(clk), .rst(rst_r), .valid_in(win_v), .a(win), .b(h),
                .valid_out(y_valid), .c(y));
        end else begin : g_lut
            mac_lut  #(.N(N), .K(K), .G(G), .PIPE(PIPE), .SIGNED(1)) u_core (
                .clk(clk), .rst(rst_r), .valid_in(win_v), .a(win), .b(h),
                .valid_out(y_valid), .c(y));
        end
    endgenerate
endmodule
