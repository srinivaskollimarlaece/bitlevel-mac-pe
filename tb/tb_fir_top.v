`timescale 1ns/1ps
// tb_fir_top : loads the 16 coefficients of fir/h.hex through the run-time
// coefficient port, streams the 2,000 samples of fir/x.hex and compares every
// output with fir/y.hex.  Run from the fir/ folder (it reads the hex files).
module tb_fir_top;
    parameter CORE = 2, G = 3, PIPE = 1;
    localparam N = 16, K = 8, W = 2*K + 4, NS = 2000;
    reg clk = 0, rst = 1, xv = 0, hwe = 0;
    reg [K-1:0] xin = 0, hd = 0; reg [3:0] ha = 0;
    wire yv; wire [W-1:0] y;
    always #2 clk = ~clk;
    fir_top #(.N(N), .K(K), .CORE(CORE), .G(G), .PIPE(PIPE)) dut (
        .clk(clk), .rst(rst), .x_valid(xv), .x_in(xin), .h_we(hwe), .h_addr(ha), .h_data(hd),
        .y_valid(yv), .y(y));
    reg [K-1:0] hm [0:N-1]; reg [K-1:0] xm [0:NS-1]; reg [W-1:0] ym [0:NS-1];
    integer i, k = 0, err = 0;
    always @(posedge clk) if (yv && k < NS) begin
        if (y !== ym[k]) begin err = err + 1; if (err < 4) $display("  mismatch y[%0d] = %h, ref %h", k, y, ym[k]); end
        k = k + 1;
    end
    initial begin
        $readmemh("h.hex", hm); $readmemh("x.hex", xm); $readmemh("y.hex", ym);
        repeat (3) @(posedge clk); #0.1 rst = 0;
        repeat (3) @(posedge clk);
        for (i = 0; i < N; i = i + 1) begin #0.1 hwe = 1; ha = i; hd = hm[i]; @(posedge clk); end
        #0.1 hwe = 0; repeat (3) @(posedge clk);
        for (i = 0; i < NS; i = i + 1) begin #0.1 xv = 1; xin = xm[i]; @(posedge clk); end
        #0.1 xv = 0; repeat (10) @(posedge clk);
        $display("FIR CORE=%0d G=%0d PIPE=%0d: %0d outputs, %0d mismatches -> %0s", CORE, G, PIPE, k, err,
                 (err == 0 && k == NS) ? "FIR PASS" : "FIR FAIL");
        $finish;
    end
endmodule
