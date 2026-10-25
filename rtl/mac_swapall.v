`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// mac_swapall : "Swap All" variant of the base paper (Fig. 2 of the paper).
// Every ROM stores the bit-count already shifted by i + j.
//   Stage 1  conversion to bit planes, cut into 4-bit groups
//   Stage 2  one ROM per (pair of planes, group), each followed by a register
//   Stage 3  adder tree adds all the registered ROM outputs
// For N = 8, K = 8, G = 4 this gives 64 pairs x 2 groups = 128 ROMs.
// Latency = 2 clock cycles.
// -----------------------------------------------------------------------------
module mac_swapall #(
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
    localparam NG = (N + G - 1) / G;
    localparam NR = K*K*NG;                 // number of ROMs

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

    wire [NR*W-1:0] rom_out;
    generate
        for (gi = 0; gi < K; gi = gi + 1) begin : g_i
            for (gj = 0; gj < K; gj = gj + 1) begin : g_j
                for (gq = 0; gq < NG; gq = gq + 1) begin : g_q
                    localparam LO = gq * G;
                    localparam GW = (LO + G <= N) ? G : (N - LO);
                    wire [W-1:0] d_w;
                    shift_rom #(.G(GW), .SH(gi + gj), .W(W)) u_rom (
                        .addr({pa[gi*N + LO +: GW], pb[gj*N + LO +: GW]}),
                        .data(d_w)
                    );
                    assign rom_out[((gi*K + gj)*NG + gq)*W +: W] = d_w;
                end
            end
        end
    endgenerate

    reg [NR*W-1:0] rom_r;
    reg [W-1:0]    sum;
    reg            v1;
    integer r;
    always @* begin
        sum = 0;
        for (r = 0; r < NR; r = r + 1)
            sum = sum + rom_r[r*W +: W];
    end

    always @(posedge clk) begin
        if (rst) begin
            rom_r     <= 0;
            v1        <= 1'b0;
            valid_out <= 1'b0;
            c         <= 0;
        end else begin
            rom_r     <= rom_out;
            v1        <= valid_in;
            c         <= sum;
            valid_out <= v1;
        end
    end
endmodule
