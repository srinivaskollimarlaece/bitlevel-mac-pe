// -----------------------------------------------------------------------------
// tb_power_app : application-like activity for power estimation of one PE.
// Instead of new random vectors every cycle (tb_power_pe.v), operand A is a
// sliding window of a sampled signal (two tones + noise, as in the FIR case
// study) and operand B holds fixed filter coefficients: the activity of a PE
// that computes an FIR filter or a convolution layer with stationary weights.
// Signed PEs (SIGNED = 1) read x.hex / h.hex; unsigned PEs read the offset-binary
// samples xu.hex and the tap magnitudes hu.hex.  The files are copied next to
// the simulation by scripts/run7.tcl.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_power_app;
    parameter N         = 16;
    parameter K         = 8;
    parameter TW        = 8;
    parameter PERIOD_PS = 6667;
    parameter SIGNED    = 0;
    parameter STEPS     = 16;
    localparam AW = 2*K + $clog2(N) + TW;
    localparam NS = 2000;

    reg              clk = 1'b0, rst = 1'b1, clear = 1'b0;
    reg              a_valid = 1'b0, b_valid = 1'b0;
    reg  [N*K-1:0]   a = 0, b = 0;
    wire             a_valid_out, b_valid_out;
    wire [N*K-1:0]   a_out, b_out;
    wire [AW-1:0]    acc;
    reg  [K-1:0]     xm [0:NS-1];
    reg  [K-1:0]     hm [0:N-1];

    always #(PERIOD_PS / 2000.0) clk = ~clk;

`ifdef RTL
    pe_wrap #(.N(N), .K(K), .TW(TW), .SIGNED(SIGNED)) dut (
`else
    pe_wrap dut (
`endif
        .clk(clk), .rst(rst), .clear(clear),
        .a_valid_in(a_valid), .a_in(a), .b_valid_in(b_valid), .b_in(b),
        .a_valid_out(a_valid_out), .a_out(a_out),
        .b_valid_out(b_valid_out), .b_out(b_out), .acc(acc));

    integer m, cyc;
    initial begin
        if (SIGNED) begin $readmemh("x.hex", xm);  $readmemh("h.hex", hm);  end
        else        begin $readmemh("xu.hex", xm); $readmemh("hu.hex", hm); end
        for (m = 0; m < N; m = m + 1) b[m*K +: K] = hm[m];
        repeat (30) @(negedge clk);
        rst = 1'b0;
        cyc = 0;
        forever begin
            @(negedge clk);
            a = {a[(N-1)*K-1:0], xm[cyc % NS]};     // window x[n], x[n-1], ...
            a_valid = 1'b1;
            b_valid = 1'b1;
            clear   = (cyc % STEPS) == 0;
            cyc = cyc + 1;
        end
    end
endmodule
