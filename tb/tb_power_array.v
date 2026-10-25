// -----------------------------------------------------------------------------
// tb_power_array : activity testbench for power estimation of the R x C array.
// It drives the routed netlist of array_wrap with random matrices: a new step
// on every clock cycle, T steps per multiplication, the accumulators cleared
// before each multiplication.  See tb_power_pe.v for how it is used.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_power_array;
    parameter R         = 3;
    parameter C         = 3;
    parameter N         = 8;
    parameter K         = 8;
    parameter TW        = 8;
    parameter PERIOD_PS = 4000;
    parameter T         = 16;       // steps per multiplication
    localparam AW = 2*K + $clog2(N) + TW;

    reg                  clk = 1'b0;
    reg                  rst = 1'b1;
    reg                  clear = 1'b0;
    reg                  in_valid = 1'b0, in_last = 1'b0;
    reg  [R*N*K-1:0]     a_rows = 0;
    reg  [C*N*K-1:0]     b_cols = 0;
    wire                 done;
    wire [R*C*AW-1:0]    result;

    always #(PERIOD_PS / 2000.0) clk = ~clk;

`ifdef RTL
    array_wrap #(.R(R), .C(C), .N(N), .K(K), .TW(TW)) dut (
`else
    array_wrap dut (
`endif
        .clk(clk), .rst(rst), .clear(clear), .in_valid(in_valid), .in_last(in_last),
        .a_rows(a_rows), .b_cols(b_cols), .done(done), .result(result));

    integer m, step;
    initial begin
        repeat (30) @(negedge clk);
        rst = 1'b0;
        forever begin
            // clear the accumulators, then T steps without gaps
            @(negedge clk);
            in_valid = 1'b0; in_last = 1'b0; clear = 1'b1;
            for (step = 0; step < T; step = step + 1) begin
                @(negedge clk);
                clear = 1'b0;
                for (m = 0; m < R*N*K; m = m + 32) a_rows[m +: 32] = $random;
                for (m = 0; m < C*N*K; m = m + 32) b_cols[m +: 32] = $random;
                in_valid = 1'b1;
                in_last  = (step == T-1);
            end
        end
    end
endmodule
