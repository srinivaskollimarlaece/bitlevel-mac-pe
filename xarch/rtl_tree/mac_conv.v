`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// mac_conv : conventional multiplier-based MAC unit (second baseline).
//     C = A1*B1 + A2*B2 + ... + AN*BN
// SIGNED = 0: unsigned K-bit operands.  SIGNED = 1: two's complement operands
// and a two's complement result of the same width.
// Cycle 1: N multipliers.  Cycle 2: adder tree.  Latency = 2 clock cycles.
// Element m of a vector occupies bits [m*K +: K].
// The attribute asks Vivado to build the arithmetic from DSP blocks.  The
// synthesis option  -max_dsp 0  overrides it and gives LUT multipliers.
// -----------------------------------------------------------------------------
(* use_dsp = "yes" *)
module mac_conv #(
    parameter N = 8,
    parameter K = 8,
    parameter SIGNED = 0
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

    reg [N*2*K-1:0] prod_r;
    reg             v1;
    reg [W-1:0]     sum;
    reg [2*K-1:0]   p;
    integer m;

    // tree-coded sum of the N registered products
    wire [N*W-1:0] pext;
    genvar gm;
    generate for (gm = 0; gm < N; gm = gm + 1) begin : g_ext
        wire [2*K-1:0] pp = prod_r[gm*2*K +: 2*K];
        assign pext[gm*W +: W] = SIGNED ? {{(W-2*K){pp[2*K-1]}}, pp} : {{(W-2*K){1'b0}}, pp};
    end endgenerate
    wire [W-1:0] sum_t;
    addtree #(.M(N), .WI(W), .WO(W)) u_sum (.x(pext), .y(sum_t));
    always @* sum = sum_t;

    always @(posedge clk) begin
        if (rst) begin
            prod_r    <= 0;
            v1        <= 1'b0;
            valid_out <= 1'b0;
            c         <= 0;
        end else begin
            for (m = 0; m < N; m = m + 1)
                if (SIGNED) prod_r[m*2*K +: 2*K] <= $signed(a[m*K +: K]) * $signed(b[m*K +: K]);
                else        prod_r[m*2*K +: 2*K] <= a[m*K +: K] * b[m*K +: K];
            v1        <= valid_in;
            c         <= sum;
            valid_out <= v1;
        end
    end
endmodule
