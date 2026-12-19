`timescale 1ns/1ps
// tb_pipe : self-checking test of every core with and without the pipeline
// register (PIPE = 0, 1), unsigned and signed: corner cases + NR random vectors.
// The result of each core is compared with a reference computed here.
module tb_pipe;
    parameter N = 16, K = 8, NR = 2000;
    localparam W = 2*K + $clog2(N);
    reg clk = 0, rst = 1, valid_in = 0;
    reg [N*K-1:0] a, b;
    always #2 clk = ~clk;

    // designs under test: name, core
    `define DUT(nm, inst) \
        wire v_``nm; wire [W-1:0] c_``nm; inst
    `DUT(conv0,  mac_conv #(.N(N),.K(K),.SIGNED(0),.PIPE(0)) u_conv0 (clk,rst,valid_in,a,b,v_conv0,c_conv0);)
    `DUT(conv1,  mac_conv #(.N(N),.K(K),.SIGNED(0),.PIPE(1)) u_conv1 (clk,rst,valid_in,a,b,v_conv1,c_conv1);)
    `DUT(conv1s, mac_conv #(.N(N),.K(K),.SIGNED(1),.PIPE(1)) u_conv1s(clk,rst,valid_in,a,b,v_conv1s,c_conv1s);)
    `DUT(pure0,  mac_pure #(.N(N),.K(K),.PIPE(0)) u_pure0 (clk,rst,valid_in,a,b,v_pure0,c_pure0);)
    `DUT(pure1,  mac_pure #(.N(N),.K(K),.PIPE(1)) u_pure1 (clk,rst,valid_in,a,b,v_pure1,c_pure1);)
    `DUT(g2p,    mac_lut  #(.N(N),.K(K),.G(2),.PIPE(1)) u_g2p (clk,rst,valid_in,a,b,v_g2p,c_g2p);)
    `DUT(g3p,    mac_lut  #(.N(N),.K(K),.G(3),.PIPE(1)) u_g3p (clk,rst,valid_in,a,b,v_g3p,c_g3p);)
    `DUT(g4p,    mac_lut  #(.N(N),.K(K),.G(4),.PIPE(1)) u_g4p (clk,rst,valid_in,a,b,v_g4p,c_g4p);)
    `DUT(g2ps,   mac_lut  #(.N(N),.K(K),.G(2),.PIPE(1),.SIGNED(1)) u_g2ps (clk,rst,valid_in,a,b,v_g2ps,c_g2ps);)
    `DUT(g4ps,   mac_lut  #(.N(N),.K(K),.G(4),.PIPE(1),.SIGNED(1)) u_g4ps (clk,rst,valid_in,a,b,v_g4ps,c_g4ps);)

    // reference results, in input order
    reg [W-1:0] ref_u [0:NR+99];
    reg [W-1:0] ref_s [0:NR+99];
    integer nin = 0, m;
    reg signed [W-1:0] ss; reg [W-1:0] su;
    task apply; input [N*K-1:0] x, y; begin
        a = x; b = y; valid_in = 1;
        su = 0; ss = 0;
        for (m = 0; m < N; m = m + 1) begin
            su = su + x[m*K +: K] * y[m*K +: K];
            ss = ss + $signed(x[m*K +: K]) * $signed(y[m*K +: K]);
        end
        ref_u[nin] = su; ref_s[nin] = ss; nin = nin + 1;
        @(posedge clk); #0.1;
    end endtask

    // checkers: count outputs of each design and compare
    `define CHK(nm, REF) \
        integer k_``nm = 0, e_``nm = 0; \
        always @(posedge clk) if (!rst && v_``nm) begin \
            if (c_``nm !== REF[k_``nm]) begin e_``nm = e_``nm + 1; \
                if (e_``nm < 4) $display("  MISMATCH %s #%0d: %h ref %h", `"nm`", k_``nm, c_``nm, REF[k_``nm]); end \
            k_``nm = k_``nm + 1; end
    `CHK(conv0, ref_u) `CHK(conv1, ref_u) `CHK(conv1s, ref_s) `CHK(pure0, ref_u) `CHK(pure1, ref_u)
    `CHK(g2p, ref_u) `CHK(g3p, ref_u) `CHK(g4p, ref_u) `CHK(g2ps, ref_s) `CHK(g4ps, ref_s)

    integer r, seed = 7;
    reg [N*K-1:0] x, y;
    initial begin
        a = 0; b = 0;
        repeat (3) @(posedge clk); #0.1 rst = 0;
        apply({N*K{1'b0}}, {N*K{1'b0}});
        apply({N*K{1'b1}}, {N*K{1'b1}});
        apply({N{1'b1, {K-1{1'b0}}}}, {N{1'b1, {K-1{1'b0}}}});   // most negative values
        apply({N{1'b0, {K-1{1'b1}}}}, {N{1'b1, {K-1{1'b0}}}});
        for (r = 0; r < NR; r = r + 1) begin
            for (m = 0; m < N; m = m + 1) begin x[m*K +: K] = $random(seed); y[m*K +: K] = $random(seed); end
            apply(x, y);
        end
        valid_in = 0; repeat (6) @(posedge clk);
        `define REP(nm) $display("  %-7s %0d results, %0d mismatches -> %s", `"nm`", k_``nm, e_``nm, (e_``nm==0 && k_``nm==nin) ? "PASS" : "FAIL");
        `REP(conv0) `REP(conv1) `REP(conv1s) `REP(pure0) `REP(pure1) `REP(g2p) `REP(g3p) `REP(g4p) `REP(g2ps) `REP(g4ps)
        $finish;
    end
endmodule
