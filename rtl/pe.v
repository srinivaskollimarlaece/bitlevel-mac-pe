`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// pe : Processing Element = MAC core + accumulator (Fig. 3b of the base paper).
//   - a_in arrives from the left neighbour and is passed to the right.
//   - b_in arrives from the top neighbour and is passed to the bottom.
//   - The core computes  c = a_in(1)*b_in(1) + ... + a_in(N)*b_in(N).
//   - The accumulator adds every valid core result:  acc = acc + c.
// CORE selects the MAC unit, so the same PE is used for every comparison:
//   0 conventional multiplier-based   1 pure digital (base paper)
//   2 count tables, group size G      (G = 4 is Swap A&C; G = 3, 2 proposed)
//   3 Swap All (base paper)           4 count tables in block RAM
// PIPE = 1 (CORE 0, 1 and 2) adds one cycle of core latency: see mac_lut.v,
//   mac_conv.v and mac_pure.v (equivalently pipelined baselines).
// SIGNED = 1 (CORE 0 and 2) uses two's complement operands, results and accumulator.
// The accumulator has TW extra bits, enough for 2^TW accumulation steps.
// -----------------------------------------------------------------------------
module pe #(
    parameter N    = 8,
    parameter K    = 8,
    parameter G    = 3,
    parameter CORE = 2,
    parameter TW   = 8,
    parameter PIPE = 0,            // 1: extra pipeline register in the CORE 2 table stage
    parameter SIGNED = 0           // 1: two's complement operands (CORE 0 and CORE 2 only)
) (
    input  wire                             clk,
    input  wire                             rst,
    input  wire                             clear,        // clear the accumulator
    input  wire                             a_valid_in,   // from left
    input  wire [N*K-1:0]                   a_in,
    input  wire                             b_valid_in,   // from top
    input  wire [N*K-1:0]                   b_in,
    output reg                              a_valid_out,  // to right
    output reg  [N*K-1:0]                   a_out,
    output reg                              b_valid_out,  // to bottom
    output reg  [N*K-1:0]                   b_out,
    output reg  [2*K+$clog2(N)+TW-1:0]      acc
);
    localparam W = 2*K + $clog2(N);

    wire         core_valid_in = a_valid_in & b_valid_in;
    wire [W-1:0] core_c;
    wire         core_valid;

    generate
        if (CORE == 0) begin : g_conv
            mac_conv    #(.N(N), .K(K), .SIGNED(SIGNED), .PIPE(PIPE)) u_core (.clk(clk), .rst(rst), .valid_in(core_valid_in), .a(a_in), .b(b_in), .valid_out(core_valid), .c(core_c));
        end else if (CORE == 1) begin : g_pure
            mac_pure    #(.N(N), .K(K), .PIPE(PIPE)) u_core (.clk(clk), .rst(rst), .valid_in(core_valid_in), .a(a_in), .b(b_in), .valid_out(core_valid), .c(core_c));
        end else if (CORE == 2) begin : g_lut
            mac_lut     #(.N(N), .K(K), .G(G), .PIPE(PIPE), .SIGNED(SIGNED)) u_core (.clk(clk), .rst(rst), .valid_in(core_valid_in), .a(a_in), .b(b_in), .valid_out(core_valid), .c(core_c));
        end else if (CORE == 3) begin : g_swapall
            mac_swapall #(.N(N), .K(K), .G(G)) u_core (.clk(clk), .rst(rst), .valid_in(core_valid_in), .a(a_in), .b(b_in), .valid_out(core_valid), .c(core_c));
        end else begin : g_bram
            mac_bram    #(.N(N), .K(K), .G(G)) u_core (.clk(clk), .rst(rst), .valid_in(core_valid_in), .a(a_in), .b(b_in), .valid_out(core_valid), .c(core_c));
        end
    endgenerate

    always @(posedge clk) begin
        if (rst) begin
            a_valid_out <= 1'b0;
            b_valid_out <= 1'b0;
            a_out       <= 0;
            b_out       <= 0;
            acc         <= 0;
        end else begin
            // pass the data on to the right and bottom neighbours
            a_valid_out <= a_valid_in;
            b_valid_out <= b_valid_in;
            a_out       <= a_in;
            b_out       <= b_in;
            // accumulator
            if (clear)
                acc <= 0;
            else if (core_valid)
                acc <= acc + {{TW{SIGNED != 0 && core_c[W-1]}}, core_c};   // sign-extended when SIGNED
        end
    end
endmodule
