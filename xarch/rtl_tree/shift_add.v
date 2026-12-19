`timescale 1ns/1ps
// shift_add (tree-coded): C = sum over s of (S_s << s) as a balanced adder tree.
module shift_add #(
    parameter N  = 8, parameter K  = 8, parameter NS = 2*K-1,
    parameter SW = $clog2(N*K+1), parameter W  = 2*K+$clog2(N)
) (
    input  wire [NS*SW-1:0] s,
    output wire [W-1:0]     c
);
    wire [NS*W-1:0] t;
    genvar k;
    generate for (k = 0; k < NS; k = k + 1) begin : g_t
        wire [W-1:0] e = s[k*SW +: SW];
        assign t[k*W +: W] = e << k;
    end endgenerate
    addtree #(.M(NS), .WI(W), .WO(W)) u_tree (.x(t), .y(c));
endmodule
