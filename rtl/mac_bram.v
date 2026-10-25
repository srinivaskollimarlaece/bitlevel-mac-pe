`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// mac_bram : bit-level MAC with the count tables read synchronously, so that
// they can be placed in block RAM (Modification 1).
// Cycle 1: table read (the table's own output register).
// Cycle 2: merge, shift and add.  Latency = 2 clock cycles.
// -----------------------------------------------------------------------------
module mac_bram #(
    parameter N = 8,
    parameter K = 8,
    parameter G = 4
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
    localparam NG = (N + G - 1) / G;
    localparam CW = $clog2(G + 1);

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

    wire [K*K*NG*CW-1:0] cnt_r;             // registered inside the tables
    generate
        for (gi = 0; gi < K; gi = gi + 1) begin : g_i
            for (gj = 0; gj < K; gj = gj + 1) begin : g_j
                for (gq = 0; gq < NG; gq = gq + 1) begin : g_q
                    localparam LO = gq * G;
                    localparam GW = (LO + G <= N) ? G : (N - LO);
                    wire [CW-1:0] c_w;
                    count_rom_sync #(.G(GW), .CW(CW)) u_rom (
                        .clk  (clk),
                        .addr ({pa[gi*N + LO +: GW], pb[gj*N + LO +: GW]}),
                        .count(c_w)
                    );
                    assign cnt_r[((gi*K + gj)*NG + gq)*CW +: CW] = c_w;
                end
            end
        end
    endgenerate

    reg  [NS*SW-1:0] s_comb;
    wire [W-1:0]     c_comb;
    reg              v1;
    integer i, j, q;
    always @* begin
        s_comb = 0;
        for (i = 0; i < K; i = i + 1)
            for (j = 0; j < K; j = j + 1)
                for (q = 0; q < NG; q = q + 1)
                    s_comb[(i+j)*SW +: SW] = s_comb[(i+j)*SW +: SW]
                                           + cnt_r[((i*K + j)*NG + q)*CW +: CW];
    end

    shift_add #(.N(N), .K(K)) u_shift_add (.s(s_comb), .c(c_comb));

    always @(posedge clk) begin
        if (rst) begin
            v1        <= 1'b0;
            valid_out <= 1'b0;
            c         <= 0;
        end else begin
            v1        <= valid_in;
            c         <= c_comb;
            valid_out <= v1;
        end
    end
endmodule
