`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// mac_pure : "pure digital circuit" of the base paper (no multiplier, no table).
//   Step 1  bit product  a(m,i) AND b(m,j)            -> AND gate
//   Step 2  sum over the N elements                   -> bit-count
//   Step 3  counts with equal shift s = i + j merged  -> 2K-1 sums S_s
//   Step 4  C = sum of ( S_s << s )                   -> shift and accumulate
// PIPE = 0: cycle 1 steps 1 to 3, cycle 2 step 4.  Latency 2 cycles.
// PIPE = 1: the same register position as the pipelined table PE (G3P), as
//           an equivalently pipelined baseline: cycle 1 steps 1 and 2 (the
//           count of every plane pair), cycle 2 step 3, cycle 3 step 4.
//           Latency 3 cycles, one result per cycle.
// -----------------------------------------------------------------------------
module mac_pure #(
    parameter N = 8,
    parameter K = 8,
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
    localparam W  = 2*K + $clog2(N);
    localparam NS = 2*K - 1;
    localparam SW = $clog2(N*K + 1);

    localparam PW = $clog2(N + 1);           // width of one plane-pair count

    reg  [NS*SW-1:0] s_comb, s_r;
    reg  [K*K*PW-1:0] p_comb, p_r;          // plane-pair counts (PIPE = 1)
    reg  [NS*SW-1:0] s2_comb;
    wire [W-1:0]     c_comb;
    reg              v1, v0;
    integer i, j, m;

    always @* begin
        // PIPE = 0: AND gates, bit-count and merge of equal shifts in one cycle
        s_comb = 0;
        for (i = 0; i < K; i = i + 1)
            for (j = 0; j < K; j = j + 1)
                for (m = 0; m < N; m = m + 1)
                    s_comb[(i+j)*SW +: SW] = s_comb[(i+j)*SW +: SW]
                                           + (a[m*K+i] & b[m*K+j]);
        // PIPE = 1, cycle 1: count of every plane pair (i, j)
        p_comb = 0;
        for (i = 0; i < K; i = i + 1)
            for (j = 0; j < K; j = j + 1)
                for (m = 0; m < N; m = m + 1)
                    p_comb[(i*K + j)*PW +: PW] = p_comb[(i*K + j)*PW +: PW]
                                               + (a[m*K+i] & b[m*K+j]);
        // PIPE = 1, cycle 2: merge of pair counts with equal shift
        s2_comb = 0;
        for (i = 0; i < K; i = i + 1)
            for (j = 0; j < K; j = j + 1)
                s2_comb[(i+j)*SW +: SW] = s2_comb[(i+j)*SW +: SW] + p_r[(i*K + j)*PW +: PW];
    end

    shift_add #(.N(N), .K(K)) u_shift_add (.s(s_r), .c(c_comb));

    always @(posedge clk) begin
        if (rst) begin
            s_r       <= 0;
            p_r       <= 0;
            v0        <= 1'b0;
            v1        <= 1'b0;
            valid_out <= 1'b0;
            c         <= 0;
        end else if (PIPE == 0) begin
            s_r       <= s_comb;
            v1        <= valid_in;
            c         <= c_comb;
            valid_out <= v1;
        end else begin
            p_r       <= p_comb;
            v0        <= valid_in;
            s_r       <= s2_comb;
            v1        <= v0;
            c         <= c_comb;
            valid_out <= v1;
        end
    end
endmodule
