`timescale 1ns/1ps
// addtree : balanced binary adder tree of M operands (heap layout, depth ceil(log2 M)).
// Used so that every design is coded with explicit trees: Vivado rebalances
// sequential "sum = sum + x" loops automatically, Yosys does not.
module addtree #(parameter M = 8, parameter WI = 8, parameter WO = 12) (
    input  wire [M*WI-1:0] x,
    output wire [WO-1:0]   y
);
    wire [WO-1:0] nd [0:2*M-2];
    genvar k;
    generate
        for (k = 0; k < M; k = k + 1) begin : g_leaf
            assign nd[M-1+k] = {{(WO-WI){1'b0}}, x[k*WI +: WI]};
        end
        for (k = M-2; k >= 0; k = k - 1) begin : g_node
            assign nd[k] = nd[2*k+1] + nd[2*k+2];
        end
    endgenerate
    assign y = nd[0];
endmodule
