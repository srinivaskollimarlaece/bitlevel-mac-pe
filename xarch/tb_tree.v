`timescale 1ns/1ps
// tb_tree: checks the tree-coded mac_lut (G = 2, 3, 4; PIPE = 0, 1) and mac_conv against a behavioural reference,
// N = 16, K = 8, for unsigned (SG = 0) or signed (SG = 1) operands: corner cases plus NR random vectors.
module tb_tree;
    parameter SG = 0, NR = 1500;
    localparam N = 16, K = 8, W = 2*K + 4, ND = 7, L = 3;
    reg clk = 0, rst = 1, vin = 0; always #2 clk = ~clk;
    reg [N*K-1:0] a = 0, b = 0;
    wire [W-1:0] c [0:ND-1]; wire v [0:ND-1];
    mac_lut  #(.N(N),.K(K),.G(2),.PIPE(0),.SIGNED(SG)) d0 (clk,rst,vin,a,b,v[0],c[0]);
    mac_lut  #(.N(N),.K(K),.G(3),.PIPE(0),.SIGNED(SG)) d1 (clk,rst,vin,a,b,v[1],c[1]);
    mac_lut  #(.N(N),.K(K),.G(4),.PIPE(0),.SIGNED(SG)) d2 (clk,rst,vin,a,b,v[2],c[2]);
    mac_lut  #(.N(N),.K(K),.G(2),.PIPE(1),.SIGNED(SG)) d3 (clk,rst,vin,a,b,v[3],c[3]);
    mac_lut  #(.N(N),.K(K),.G(3),.PIPE(1),.SIGNED(SG)) d4 (clk,rst,vin,a,b,v[4],c[4]);
    mac_lut  #(.N(N),.K(K),.G(4),.PIPE(1),.SIGNED(SG)) d5 (clk,rst,vin,a,b,v[5],c[5]);
    mac_conv #(.N(N),.K(K),.SIGNED(SG))                d6 (clk,rst,vin,a,b,v[6],c[6]);
    function [W-1:0] refm; input [N*K-1:0] x, y; integer m; reg signed [W-1:0] s; begin
        s = 0;
        for (m = 0; m < N; m = m + 1)
            if (SG) s = s + $signed(x[m*K +: K]) * $signed(y[m*K +: K]);
            else    s = s + x[m*K +: K] * y[m*K +: K];
        refm = s; end endfunction
    reg [W-1:0] exp_q [0:4095]; integer nin = 0, i, j, cnt [0:ND-1], err = 0;
    initial for (j = 0; j < ND; j = j + 1) cnt[j] = 0;
    task send(input [N*K-1:0] x, input [N*K-1:0] y); begin @(posedge clk); a <= x; b <= y; vin <= 1; exp_q[nin] = refm(x, y); nin = nin + 1; end endtask
    initial begin
        repeat (3) @(posedge clk); rst <= 0;
        send({N*K{1'b0}}, {N*K{1'b0}}); send({N*K{1'b1}}, {N*K{1'b1}});
        send({N{8'h80}}, {N{8'h80}}); send({N{8'h80}}, {N{8'h7f}}); send({N{8'hff}}, {N{8'hff}});
        for (i = 0; i < NR; i = i + 1) send({$random,$random,$random,$random}, {$random,$random,$random,$random});
        @(posedge clk); vin <= 0; repeat (8) @(posedge clk);
        for (j = 0; j < ND; j = j + 1) if (cnt[j] != nin) begin err = err + 1; $display("design %0d: %0d of %0d outputs", j, cnt[j], nin); end
        $display("SG=%0d vectors=%0d errors=%0d -> %s", SG, nin, err, err ? "FAIL" : "PASS"); $finish;
    end
    genvar g;
    generate for (g = 0; g < ND; g = g + 1) begin : chk
        always @(posedge clk) if (v[g]) begin
            if (c[g] !== exp_q[cnt[g]]) begin err = err + 1; if (err < 5) $display("MISMATCH design %0d idx %0d got %h exp %h", g, cnt[g], c[g], exp_q[cnt[g]]); end
            cnt[g] = cnt[g] + 1; end
    end endgenerate
endmodule
