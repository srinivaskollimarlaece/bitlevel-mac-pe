`timescale 1ns/1ps
// tb_fir: 16-tap signed FIR filter y[n] = sum_k h[k] x[n-k] computed by one PE core per output.
// A tapped delay line supplies x[n..n-15] every cycle; coefficients are held in a register
// (they can be reloaded at run time).  Every output is compared with the Python reference.
module tb_fir;
    localparam N = 16, K = 8, W = 2*K + 4, S = 2000;
    reg clk = 0, rst = 1, vin = 0;
    always #2 clk = ~clk;
    reg [K-1:0] hm [0:N-1];  reg [K-1:0] xm [0:S-1];  reg [W-1:0] ym [0:S-1];
    reg [N*K-1:0] line = 0;  wire [N*K-1:0] coef;
    genvar g; generate for (g = 0; g < N; g = g + 1) begin : gc assign coef[g*K +: K] = hm[g]; end endgenerate
    wire [W-1:0] c_p, c_c; wire v_p, v_c;
    mac_lut  #(.N(N), .K(K), .G(3), .PIPE(1), .SIGNED(1)) u_g3ps (.clk(clk), .rst(rst), .valid_in(vin), .a(line), .b(coef), .valid_out(v_p), .c(c_p));
    mac_conv #(.N(N), .K(K), .SIGNED(1))                  u_conv (.clk(clk), .rst(rst), .valid_in(vin), .a(line), .b(coef), .valid_out(v_c), .c(c_c));
    integer i, np = 0, nc = 0, ep = 0, ec = 0;
    initial begin
        $readmemh("h.hex", hm); $readmemh("x.hex", xm); $readmemh("y.hex", ym);
        repeat (3) @(posedge clk); rst <= 0;
        for (i = 0; i < S; i = i + 1) begin
            @(posedge clk); line <= {line[(N-1)*K-1:0], xm[i]}; vin <= 1;
        end
        @(posedge clk); vin <= 0; repeat (6) @(posedge clk);
        $display("G3P-S: %0d outputs, %0d errors;  Conv-S: %0d outputs, %0d errors", np, ep, nc, ec);
        if (np == S && nc == S && ep == 0 && ec == 0) $display("FIR PASS"); else $display("FIR FAIL");
        $finish;
    end
    always @(posedge clk) begin
        if (v_p) begin if (c_p !== ym[np]) ep = ep + 1; np = np + 1; end
        if (v_c) begin if (c_c !== ym[nc]) ec = ec + 1; nc = nc + 1; end
    end
endmodule
