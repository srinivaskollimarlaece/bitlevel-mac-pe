`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// mac_lut : bit-level MAC with count tables and a parameterised group size G.
//   G = 4  ->  "Swap A&C" of the base paper (AND gate and bit-count in a ROM)
//   G = 3, G = 2  ->  proposed smaller groups (Modification 2)
// Each bit plane (N bits, one bit from every element) is cut into groups of
// G bits.  For every pair of planes (i, j) and every group q, a count_rom
// returns the bit-count of that group.  Counts with equal shift s = i + j are
// merged, then shifted and added.
// PIPE = 0 : cycle 1 tables and merge, cycle 2 shift and add.  Latency 2.
// PIPE = 1 : Stage 1 split by one extra register (proposed improvement):
//            cycle 1 tables and the count of each plane pair (sum over groups),
//            cycle 2 merge of counts with equal shift, cycle 3 shift and add.
//            Latency 3 cycles, same throughput (one result per cycle).
// SIGNED = 1 : two's complement operands.  Bit K-1 of a value has weight
//            -2^(K-1), so the pairs (i, j) with exactly one of i, j = K-1
//            carry a negative sign.  Their counts are merged into a second
//            set of sums S-, and the result is shift_add(S+) - shift_add(S-).
//            The tables are unchanged: only the merge sorts each count into
//            S+ or S-, and one subtractor is added at the end.
// -----------------------------------------------------------------------------
module mac_lut #(
    parameter N    = 8,
    parameter K    = 8,
    parameter G    = 4,
    parameter PIPE = 0,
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
    localparam W  = 2*K + $clog2(N);
    localparam NS = 2*K - 1;
    localparam SW = $clog2(N*K + 1);
    localparam NG = (N + G - 1) / G;        // groups per plane
    localparam CW = $clog2(G + 1);          // width of one count

    // Stage 1 of the paper: conversion to bit planes.
    // pa[i*N + m] = bit i of element m of A
    wire [K*N-1:0] pa, pb;
    genvar gi, gj, gq, gm;
    generate
        for (gi = 0; gi < K; gi = gi + 1) begin : g_plane
            for (gm = 0; gm < N; gm = gm + 1) begin : g_elem
                assign pa[gi*N + gm] = a[gm*K + gi];
                assign pb[gi*N + gm] = b[gm*K + gi];
            end
        end
    endgenerate

    // Stage 2 of the paper: table look-up.
    wire [K*K*NG*CW-1:0] cnt;
    generate
        for (gi = 0; gi < K; gi = gi + 1) begin : g_i
            for (gj = 0; gj < K; gj = gj + 1) begin : g_j
                for (gq = 0; gq < NG; gq = gq + 1) begin : g_q
                    localparam LO = gq * G;
                    localparam GW = (LO + G <= N) ? G : (N - LO);  // last group may be smaller
                    wire [CW-1:0] c_w;
                    count_rom #(.G(GW), .CW(CW)) u_rom (
                        .addr ({pa[gi*N + LO +: GW], pb[gj*N + LO +: GW]}),
                        .count(c_w)
                    );
                    assign cnt[((gi*K + gj)*NG + gq)*CW +: CW] = c_w;
                end
            end
        end
    endgenerate

    // Merge of counts with equal shift
    localparam PW = $clog2(N + 1);          // width of one plane-pair count
    reg  [NS*SW-1:0] s_comb, s_r;          // S+ : pairs with positive weight
    reg  [NS*SW-1:0] sn_comb, sn_r;        // S- : pairs with negative weight (SIGNED only)
    wire [W-1:0]     c_pos, c_neg, c_comb;
    reg              v1;
    integer i, j, q;

    // pair (i, j) has negative weight when exactly one of i, j is the sign bit
    function neg_pair;
        input integer ii, jj;
        begin
            neg_pair = (SIGNED != 0) && ((ii == K-1) != (jj == K-1));
        end
    endfunction

    // Stage 3 of the paper: shift and accumulate
    shift_add #(.N(N), .K(K)) u_shift_add (.s(s_r), .c(c_pos));
    generate
        if (SIGNED != 0) begin : g_signed
            shift_add #(.N(N), .K(K)) u_shift_add_neg (.s(sn_r), .c(c_neg));
            assign c_comb = c_pos - c_neg;
        end else begin : g_unsigned
            assign c_neg  = {W{1'b0}};
            assign c_comb = c_pos;
        end
    endgenerate

    generate
        if (PIPE == 0) begin : g_nopipe
            // tree-coded merge: for every shift s, add all group counts of pairs with i + j = s
            genvar gs, gt;
            for (gs = 0; gs < NS; gs = gs + 1) begin : g_s
                wire [K*NG*CW-1:0] tp, tn;
                for (gt = 0; gt < K*NG; gt = gt + 1) begin : g_t
                    localparam II = gt / NG, QQ = gt % NG, JJ = gs - II;
                    localparam OK = (JJ >= 0) && (JJ < K);
                    localparam NEG = (SIGNED != 0) && ((II == K-1) != (JJ == K-1));
                    if (OK) begin : g_ok
                        wire [CW-1:0] v = cnt[((II*K + JJ)*NG + QQ)*CW +: CW];
                        assign tp[gt*CW +: CW] = NEG ? {CW{1'b0}} : v;
                        assign tn[gt*CW +: CW] = NEG ? v : {CW{1'b0}};
                    end else begin : g_no
                        assign tp[gt*CW +: CW] = {CW{1'b0}};
                        assign tn[gt*CW +: CW] = {CW{1'b0}};
                    end
                end
                wire [SW-1:0] yp, yn;
                addtree #(.M(K*NG), .WI(CW), .WO(SW)) u_p (.x(tp), .y(yp));
                addtree #(.M(K*NG), .WI(CW), .WO(SW)) u_n (.x(tn), .y(yn));
                always @* begin s_comb[gs*SW +: SW] = yp; sn_comb[gs*SW +: SW] = yn; end
            end
            always @(posedge clk) begin
                if (rst) begin
                    s_r <= 0; sn_r <= 0; v1 <= 1'b0; valid_out <= 1'b0; c <= 0;
                end else begin
                    s_r <= s_comb; sn_r <= sn_comb; v1 <= valid_in; c <= c_comb; valid_out <= v1;
                end
            end
        end else begin : g_pipe
            // cycle 1: count of every plane pair (i, j) = sum of its group counts
            reg [K*K*PW-1:0] p_comb, p_r;
            reg              v0;
            // tree-coded pair counts (cycle 1) and merge (cycle 2)
            genvar gp, gs2, gt2;
            for (gp = 0; gp < K*K; gp = gp + 1) begin : g_pc
                wire [PW-1:0] y;
                addtree #(.M(NG), .WI(CW), .WO(PW)) u_pc (.x(cnt[gp*NG*CW +: NG*CW]), .y(y));
                always @* p_comb[gp*PW +: PW] = y;
            end
            for (gs2 = 0; gs2 < NS; gs2 = gs2 + 1) begin : g_s2
                wire [K*PW-1:0] tp, tn;
                for (gt2 = 0; gt2 < K; gt2 = gt2 + 1) begin : g_t2
                    localparam JJ = gs2 - gt2;
                    localparam OK = (JJ >= 0) && (JJ < K);
                    localparam NEG = (SIGNED != 0) && ((gt2 == K-1) != (JJ == K-1));
                    if (OK) begin : g_ok
                        wire [PW-1:0] v = p_r[(gt2*K + JJ)*PW +: PW];
                        assign tp[gt2*PW +: PW] = NEG ? {PW{1'b0}} : v;
                        assign tn[gt2*PW +: PW] = NEG ? v : {PW{1'b0}};
                    end else begin : g_no
                        assign tp[gt2*PW +: PW] = {PW{1'b0}};
                        assign tn[gt2*PW +: PW] = {PW{1'b0}};
                    end
                end
                wire [SW-1:0] yp, yn;
                addtree #(.M(K), .WI(PW), .WO(SW)) u_p (.x(tp), .y(yp));
                addtree #(.M(K), .WI(PW), .WO(SW)) u_n (.x(tn), .y(yn));
                always @* begin s_comb[gs2*SW +: SW] = yp; sn_comb[gs2*SW +: SW] = yn; end
            end
            always @(posedge clk) begin
                if (rst) begin
                    p_r <= 0; v0 <= 1'b0; s_r <= 0; sn_r <= 0; v1 <= 1'b0; valid_out <= 1'b0; c <= 0;
                end else begin
                    p_r <= p_comb; v0 <= valid_in;
                    s_r <= s_comb; sn_r <= sn_comb; v1 <= v0;
                    c   <= c_comb; valid_out <= v1;
                end
            end
        end
    endgenerate
endmodule
