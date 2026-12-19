`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// mac_conv : conventional multiplier-based MAC unit (second baseline).
//     C = A1*B1 + A2*B2 + ... + AN*BN
// SIGNED = 0: unsigned K-bit operands.  SIGNED = 1: two's complement operands
// and a two's complement result of the same width.
// PIPE = 0: cycle 1 N multipliers, cycle 2 adder tree.  Latency 2 cycles.
// PIPE = 1: the adder tree is cut by one register (equivalently pipelined
//           baseline for the comparison with G3P): cycle 1 multipliers,
//           cycle 2 sums of groups of PG products, cycle 3 sum of the group
//           sums.  Latency 3 cycles, one result per cycle.
// Element m of a vector occupies bits [m*K +: K].
// The attribute asks Vivado to build the arithmetic from DSP blocks.  The
// synthesis option  -max_dsp 0  overrides it and gives LUT multipliers.
// -----------------------------------------------------------------------------
(* use_dsp = "yes" *)
module mac_conv #(
    parameter N = 8,
    parameter K = 8,
    parameter SIGNED = 0,
    parameter PIPE = 0
) (
    input  wire                        clk,
    input  wire                        rst,
    input  wire                        valid_in,
    input  wire [N*K-1:0]              a,
    input  wire [N*K-1:0]              b,
    output reg                         valid_out,
    output reg  [2*K+$clog2(N)-1:0]    c
);
    localparam W = 2*K + $clog2(N);

    localparam PG = 4;                       // products per group (PIPE = 1)
    localparam NP = (N + PG - 1) / PG;       // number of groups

    reg [N*2*K-1:0] prod_r;
    reg             v1;
    reg [W-1:0]     sum;
    reg [2*K-1:0]   p;
    reg [NP*W-1:0]  gs_comb, gs_r;           // group sums (PIPE = 1)
    reg [W-1:0]     sum2;
    reg             v2;
    integer m, g;

    // sign- or zero-extended product m
    function [W-1:0] ext;
        input [2*K-1:0] x;
        begin
            if (SIGNED) ext = {{(W-2*K){x[2*K-1]}}, x};
            else        ext = {{(W-2*K){1'b0}}, x};
        end
    endfunction

    always @* begin
        sum = 0;
        for (m = 0; m < N; m = m + 1) begin
            p   = prod_r[m*2*K +: 2*K];
            sum = sum + ext(p);
        end
        gs_comb = 0;
        for (m = 0; m < N; m = m + 1)
            gs_comb[(m/PG)*W +: W] = gs_comb[(m/PG)*W +: W] + ext(prod_r[m*2*K +: 2*K]);
        sum2 = 0;
        for (g = 0; g < NP; g = g + 1)
            sum2 = sum2 + gs_r[g*W +: W];
    end

    always @(posedge clk) begin
        if (rst) begin
            prod_r    <= 0;
            v1        <= 1'b0;
            v2        <= 1'b0;
            gs_r      <= 0;
            valid_out <= 1'b0;
            c         <= 0;
        end else begin
            for (m = 0; m < N; m = m + 1)
                if (SIGNED) prod_r[m*2*K +: 2*K] <= $signed(a[m*K +: K]) * $signed(b[m*K +: K]);
                else        prod_r[m*2*K +: 2*K] <= a[m*K +: K] * b[m*K +: K];
            v1 <= valid_in;
            if (PIPE == 0) begin
                c         <= sum;
                valid_out <= v1;
            end else begin
                gs_r      <= gs_comb;
                v2        <= v1;
                c         <= sum2;
                valid_out <= v2;
            end
        end
    end
endmodule
