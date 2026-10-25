`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// mac_pure : "pure digital circuit" of the base paper (no multiplier, no table).
//   Step 1  bit product  a(m,i) AND b(m,j)            -> AND gate
//   Step 2  sum over the N elements                   -> bit-count
//   Step 3  counts with equal shift s = i + j merged  -> 2K-1 sums S_s
//   Step 4  C = sum of ( S_s << s )                   -> shift and accumulate
// Cycle 1: steps 1 to 3.  Cycle 2: step 4.  Latency = 2 clock cycles.
// -----------------------------------------------------------------------------
module mac_pure #(
    parameter N = 8,
    parameter K = 8
) (
    input  wire                        clk,
    input  wire                        rst,
    input  wire                        valid_in,
    input  wire [N*K-1:0]              a,
    input  wire [N*K-1:0]              b,
    output reg                         valid_out,
    output reg  [2*K+$clog2(N)-1:0]    c
);
    localparam W  = 2*K + $clog2(N);
    localparam NS = 2*K - 1;
    localparam SW = $clog2(N*K + 1);

    reg  [NS*SW-1:0] s_comb, s_r;
    wire [W-1:0]     c_comb;
    reg              v1;
    integer i, j, m;

    // AND gates, bit-count and merge of equal shifts
    always @* begin
        s_comb = 0;
        for (i = 0; i < K; i = i + 1)
            for (j = 0; j < K; j = j + 1)
                for (m = 0; m < N; m = m + 1)
                    s_comb[(i+j)*SW +: SW] = s_comb[(i+j)*SW +: SW]
                                           + (a[m*K+i] & b[m*K+j]);
    end

    shift_add #(.N(N), .K(K)) u_shift_add (.s(s_r), .c(c_comb));

    always @(posedge clk) begin
        if (rst) begin
            s_r       <= 0;
            v1        <= 1'b0;
            valid_out <= 1'b0;
            c         <= 0;
        end else begin
            s_r       <= s_comb;
            v1        <= valid_in;
            c         <= c_comb;
            valid_out <= v1;
        end
    end
endmodule
