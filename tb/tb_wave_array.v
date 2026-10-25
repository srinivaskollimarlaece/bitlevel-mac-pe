// -----------------------------------------------------------------------------
// tb_wave_array : waveform testbench for the thesis figures.
// The 3 x 3 example of Fig. 3a of the base paper (A = B = [1..9], N = 1) on
// the array of pipelined 3-bit PEs (CORE = 2, G = 3, PIPE = 1).
// Shows the skewed inputs, the accumulators of the diagonal PEs and done.
// Expected result: 30 36 42 / 66 81 96 / 102 126 150, done after
// T + R + C + 1 = 10 cycles.  Waveform file: wave_array.vcd.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_wave_array;
    localparam R = 3, C = 3, N = 1, K = 8, TW = 8, T = 3;
    localparam VW = N*K, AW = 2*K + $clog2(N) + TW;
    reg                clk = 1'b0, rst = 1'b1, clear = 1'b0, in_valid = 1'b0, in_last = 1'b0;
    reg  [R*VW-1:0]    a_rows = 0;
    reg  [C*VW-1:0]    b_cols = 0;
    wire               done;
    wire [R*C*AW-1:0]  result;
    always #2 clk = ~clk;

    systolic_array #(.R(R), .C(C), .N(N), .K(K), .G(3), .CORE(2), .TW(TW), .PIPE(1)) dut (
        .clk(clk), .rst(rst), .clear(clear), .in_valid(in_valid), .in_last(in_last),
        .a_rows(a_rows), .b_cols(b_cols), .done(done), .result(result));

    integer cyc = 0, r, c, t;
    always @(posedge clk) begin
        #1;
        $display("W %0d %b %b %0d,%0d,%0d %0d,%0d,%0d %0d %0d %0d %0d %0d %0d %0d %0d %0d %b", cyc, in_valid, in_last,
                 a_rows[0*VW +: VW], a_rows[1*VW +: VW], a_rows[2*VW +: VW],
                 b_cols[0*VW +: VW], b_cols[1*VW +: VW], b_cols[2*VW +: VW],
                 result[0*AW +: AW], result[1*AW +: AW], result[2*AW +: AW],
                 result[3*AW +: AW], result[4*AW +: AW], result[5*AW +: AW],
                 result[6*AW +: AW], result[7*AW +: AW], result[8*AW +: AW], done);
        cyc = cyc + 1;
    end

    initial begin
        $dumpfile("wave_array.vcd");
        $dumpvars(0, tb_wave_array);
        repeat (2) @(negedge clk); rst = 1'b0;
        @(negedge clk); clear = 1'b1;
        @(negedge clk); clear = 1'b0;
        for (t = 0; t < T; t = t + 1) begin
            // step t: column t of A (rows 1..3) and row t of B (columns 1..3)
            for (r = 0; r < R; r = r + 1) a_rows[r*VW +: VW] = r*T + t + 1;
            for (c = 0; c < C; c = c + 1) b_cols[c*VW +: VW] = t*C + c + 1;
            in_valid = 1'b1; in_last = (t == T-1);
            @(negedge clk);
        end
        in_valid = 1'b0; in_last = 1'b0; a_rows = 0; b_cols = 0;
        repeat (12) @(negedge clk);
        $finish;
    end
endmodule
