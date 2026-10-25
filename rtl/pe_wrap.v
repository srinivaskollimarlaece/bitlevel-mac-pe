`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// pe_wrap : timing wrapper for one PE.  Use this as the top module for
// out-of-context synthesis and implementation in Vivado.
// Every input passes through a register first, exactly as it does inside the
// array, where a PE receives its data from the registers of its neighbours.
// All timing paths are then register to register.
// The wrapper adds 2*N*K + 4 flip-flops and no LUTs.
// -----------------------------------------------------------------------------
module pe_wrap #(
    parameter N    = 8,
    parameter K    = 8,
    parameter G    = 3,
    parameter CORE = 2,
    parameter TW   = 8,
    parameter PIPE = 0,
    parameter SIGNED = 0
) (
    input  wire                             clk,
    input  wire                             rst,
    input  wire                             clear,
    input  wire                             a_valid_in,
    input  wire [N*K-1:0]                   a_in,
    input  wire                             b_valid_in,
    input  wire [N*K-1:0]                   b_in,
    output wire                             a_valid_out,
    output wire [N*K-1:0]                   a_out,
    output wire                             b_valid_out,
    output wire [N*K-1:0]                   b_out,
    output wire [2*K+$clog2(N)+TW-1:0]      acc
);
    reg             rst_r, clear_r, a_valid_r, b_valid_r;
    reg [N*K-1:0]   a_r, b_r;

    always @(posedge clk) begin
        rst_r     <= rst;
        clear_r   <= clear;
        a_valid_r <= a_valid_in;
        b_valid_r <= b_valid_in;
        a_r       <= a_in;
        b_r       <= b_in;
    end

    pe #(.N(N), .K(K), .G(G), .CORE(CORE), .TW(TW), .PIPE(PIPE), .SIGNED(SIGNED)) u_pe (
        .clk        (clk),
        .rst        (rst_r),
        .clear      (clear_r),
        .a_valid_in (a_valid_r),
        .a_in       (a_r),
        .b_valid_in (b_valid_r),
        .b_in       (b_r),
        .a_valid_out(a_valid_out),
        .a_out      (a_out),
        .b_valid_out(b_valid_out),
        .b_out      (b_out),
        .acc        (acc)
    );
endmodule
