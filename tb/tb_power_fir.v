// -----------------------------------------------------------------------------
// tb_power_fir : activity of the complete FIR filter (fir_top) for power
// estimation: loads the coefficients of h.hex through the coefficient port and
// streams the samples of x.hex, one per clock cycle.  Used by scripts/run7.tcl.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_power_fir;
    parameter PERIOD_PS = 6667;
    localparam N = 16, K = 8, W = 2*K + 4, NS = 2000;
    reg clk = 0, rst = 1, xv = 0, hwe = 0;
    reg [K-1:0] xin = 0, hd = 0; reg [3:0] ha = 0;
    wire yv; wire [W-1:0] y;
    reg [K-1:0] hm [0:N-1]; reg [K-1:0] xm [0:NS-1];
    always #(PERIOD_PS / 2000.0) clk = ~clk;
`ifdef RTL
    fir_top dut (
`else
    fir_top dut (
`endif
        .clk(clk), .rst(rst), .x_valid(xv), .x_in(xin), .h_we(hwe), .h_addr(ha), .h_data(hd),
        .y_valid(yv), .y(y));
    integer i, cyc;
    initial begin
        $readmemh("h.hex", hm); $readmemh("x.hex", xm);
        repeat (30) @(negedge clk);
        rst = 0;
        repeat (3) @(negedge clk);
        for (i = 0; i < N; i = i + 1) begin hwe = 1; ha = i; hd = hm[i]; @(negedge clk); end
        hwe = 0;
        cyc = 0;
        forever begin
            xv = 1; xin = xm[cyc % NS]; cyc = cyc + 1;
            @(negedge clk);
        end
    end
endmodule
