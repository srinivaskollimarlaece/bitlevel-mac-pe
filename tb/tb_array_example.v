// -----------------------------------------------------------------------------
// tb_array_example : the 3 x 3 matrix multiplication of Fig. 3a of the base
// paper, on a 3 x 3 systolic array with one value per step (N = 1).
//     | 1 2 3 |   | 1 2 3 |   |  30  36  42 |
//     | 4 5 6 | x | 4 5 6 | = |  66  81  96 |
//     | 7 8 9 |   | 7 8 9 |   | 102 126 150 |
// The accumulators are printed every clock cycle to show the results forming.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_array_example;
    parameter CORE = 2;
    parameter G    = 3;
    localparam R = 3, C = 3, N = 1, K = 8, TW = 8, T = 3;
    localparam VW = N*K;
    localparam AW = 2*K + $clog2(N) + TW;

    reg                clk = 1'b0, rst = 1'b1, clear = 1'b0, in_valid = 1'b0, in_last = 1'b0;
    reg  [R*VW-1:0]    a_rows = 0;
    reg  [C*VW-1:0]    b_cols = 0;
    wire               done;
    wire [R*C*AW-1:0]  result;
    always #2 clk = ~clk;

    systolic_array #(.R(R), .C(C), .N(N), .K(K), .G(G), .CORE(CORE), .TW(TW)) dut (
        .clk(clk), .rst(rst), .clear(clear), .in_valid(in_valid), .in_last(in_last),
        .a_rows(a_rows), .b_cols(b_cols), .done(done), .result(result));

    reg [K-1:0] A [0:R*T-1];      // A[r*T + t]
    reg [K-1:0] B [0:T*C-1];      // B[t*C + c]
    integer r, c, t, cyc, ok, fd;
    reg [AW-1:0] expect_v;

    task show;
        begin
            $display("  cycle %2d   | %3d %3d %3d |  | %3d %3d %3d |  | %3d %3d %3d | %s", cyc,
                result[0*AW +: AW], result[1*AW +: AW], result[2*AW +: AW],
                result[3*AW +: AW], result[4*AW +: AW], result[5*AW +: AW],
                result[6*AW +: AW], result[7*AW +: AW], result[8*AW +: AW],
                done ? "<- done" : "");
        end
    endtask

    initial begin
        for (r = 0; r < 9; r = r + 1) begin A[r] = r + 1; B[r] = r + 1; end
        repeat (3) @(negedge clk); rst = 1'b0;
        @(negedge clk); clear = 1'b1;
        @(negedge clk); clear = 1'b0;

        $display("");
        $display("3 x 3 example of Fig. 3a: accumulators (row 1 | row 2 | row 3) on every clock cycle");
        cyc = 0;
        for (t = 0; t < T; t = t + 1) begin
            for (r = 0; r < R; r = r + 1) a_rows[r*VW +: VW] = A[r*T + t];
            for (c = 0; c < C; c = c + 1) b_cols[c*VW +: VW] = B[t*C + c];
            in_valid = 1'b1; in_last = (t == T-1);
            @(negedge clk); cyc = cyc + 1; show;
        end
        in_valid = 1'b0; in_last = 1'b0;
        while (!done) begin @(negedge clk); cyc = cyc + 1; show; end

        ok = 1;
        for (r = 0; r < R; r = r + 1)
            for (c = 0; c < C; c = c + 1) begin
                expect_v = 0;
                for (t = 0; t < T; t = t + 1) expect_v = expect_v + A[r*T + t] * B[t*C + c];
                if (result[(r*C + c)*AW +: AW] !== expect_v) ok = 0;
            end
        $display("");
        $display("Expected  | 30 36 42 |  | 66 81 96 |  | 102 126 150 |");
        $display("Latency from the first step to done: %0d clock cycles (T + R + C = %0d)", cyc, T + R + C);
        if (ok && cyc == T + R + C) $display("ARRAY EXAMPLE PASS");
        else                        $display("ARRAY EXAMPLE FAIL");
        // one-line verdict file, read by scripts/run_sim.tcl
        fd = $fopen("sim_verdict.txt", "w");
        if (ok && cyc == T + R + C) $fdisplay(fd, "PASS  3 x 3 example correct, latency %0d clock cycles", cyc);
        else                        $fdisplay(fd, "FAIL  3 x 3 example");
        $fclose(fd);
        $finish;
    end
endmodule
