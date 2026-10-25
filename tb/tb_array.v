// -----------------------------------------------------------------------------
// tb_array : self-checking testbench for the systolic array.
// Each trial multiplies a random R x (T*N) matrix by a random (T*N) x C matrix
// and compares every element with a behavioural reference.  Odd trials insert
// idle cycles between steps to check that gaps in the input are handled.
// Select the MAC unit with  -P tb_array.CORE=<0..4>  and  -P tb_array.G=<2..4>.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_array;
    parameter R       = 3;
    parameter C       = 3;
    parameter N       = 8;
    parameter K       = 8;
    parameter G       = 3;
    parameter CORE    = 2;
    parameter TW      = 8;
    parameter PIPE    = 0;          // 1: pipelined table stage (CORE 2 only)
    parameter SIGNED  = 0;          // 1: two's complement operands (CORE 0 and 2)
    parameter T       = 4;          // steps per multiplication
    parameter NTRIALS = 20;
    localparam VW = N*K;
    localparam AW = 2*K + $clog2(N) + TW;

    reg                clk = 1'b0, rst = 1'b1, clear = 1'b0, in_valid = 1'b0, in_last = 1'b0;
    reg  [R*VW-1:0]    a_rows = 0;
    reg  [C*VW-1:0]    b_cols = 0;
    wire               done;
    wire [R*C*AW-1:0]  result;
    always #2 clk = ~clk;

    systolic_array #(.R(R), .C(C), .N(N), .K(K), .G(G), .CORE(CORE), .TW(TW), .PIPE(PIPE), .SIGNED(SIGNED)) dut (
        .clk(clk), .rst(rst), .clear(clear), .in_valid(in_valid), .in_last(in_last),
        .a_rows(a_rows), .b_cols(b_cols), .done(done), .result(result));

    reg [K-1:0]  A [0:R*T*N-1];        // A[(r*T + t)*N + n]
    reg [K-1:0]  B [0:T*C*N-1];        // B[(t*C + c)*N + n]
    reg [AW-1:0] E [0:R*C-1];          // expected results
    reg [AW-1:0] ae, be;
    integer r, c, t, n, trial, errors, elems, cyc, wait_cyc, lat_err, fd;

    initial begin
        errors = 0; elems = 0; lat_err = 0;
        repeat (3) @(negedge clk); rst = 1'b0;

        for (trial = 0; trial < NTRIALS; trial = trial + 1) begin
            // random matrices; trial 0 uses all ones everywhere (signed: -1), trial 1 with SIGNED the most negative value
            for (r = 0; r < R*T*N; r = r + 1) A[r] = (trial == 0) ? {K{1'b1}} : (SIGNED && trial == 1) ? {1'b1, {(K-1){1'b0}}} : $random;
            for (r = 0; r < T*C*N; r = r + 1) B[r] = (trial == 0) ? {K{1'b1}} : (SIGNED && trial == 1) ? {1'b1, {(K-1){1'b0}}} : $random;
            // behavioural reference
            for (r = 0; r < R; r = r + 1)
                for (c = 0; c < C; c = c + 1) begin
                    E[r*C + c] = 0;
                    for (t = 0; t < T; t = t + 1)
                        for (n = 0; n < N; n = n + 1) begin
                            ae = A[(r*T + t)*N + n];
                            be = B[(t*C + c)*N + n];
                            if (SIGNED) begin                       // sign-extend to AW bits
                                ae = {{(AW-K){ae[K-1]}}, ae[K-1:0]};
                                be = {{(AW-K){be[K-1]}}, be[K-1:0]};
                            end
                            E[r*C + c] = E[r*C + c] + ae * be;
                        end
                end

            @(negedge clk); clear = 1'b1;
            @(negedge clk); clear = 1'b0;
            cyc = 0;
            for (t = 0; t < T; t = t + 1) begin
                for (r = 0; r < R; r = r + 1)
                    for (n = 0; n < N; n = n + 1)
                        a_rows[(r*N + n)*K +: K] = A[(r*T + t)*N + n];
                for (c = 0; c < C; c = c + 1)
                    for (n = 0; n < N; n = n + 1)
                        b_cols[(c*N + n)*K +: K] = B[(t*C + c)*N + n];
                in_valid = 1'b1; in_last = (t == T-1);
                @(negedge clk); cyc = cyc + 1;
                if ((trial % 2) == 1 && t != T-1) begin      // idle gap
                    in_valid = 1'b0; in_last = 1'b0;
                    repeat (1 + (trial % 3)) @(negedge clk);
                end
            end
            in_valid = 1'b0; in_last = 1'b0;
            wait_cyc = 0;
            while (!done && wait_cyc < 200) begin @(negedge clk); cyc = cyc + 1; wait_cyc = wait_cyc + 1; end
            if ((trial % 2) == 0 && cyc != T + R + C + PIPE) lat_err = lat_err + 1;

            for (r = 0; r < R*C; r = r + 1) begin
                elems = elems + 1;
                if (result[r*AW +: AW] !== E[r]) begin
                    errors = errors + 1;
                    if (errors <= 3)
                        $display("  MISMATCH trial %0d element %0d: got %0d, expected %0d", trial, r, result[r*AW +: AW], E[r]);
                end
            end
        end

        $display("CORE=%0d G=%0d PIPE=%0d SIGNED=%0d: %0d x %0d array, N=%0d, T=%0d: %0d trials, %0d elements checked, %0d mismatches, latency %0d cycles  ->  %0s",
                 CORE, G, PIPE, SIGNED, R, C, N, T, NTRIALS, elems, errors, T + R + C + PIPE,
                 (errors == 0 && lat_err == 0) ? "PASS" : "FAIL");
        // one-line verdict file, read by scripts/run_sim.tcl
        fd = $fopen("sim_verdict.txt", "w");
        if (errors == 0 && lat_err == 0)
            $fdisplay(fd, "PASS  CORE=%0d G=%0d PIPE=%0d: %0d trials, %0d elements checked, 0 mismatches, latency %0d cycles", CORE, G, PIPE, NTRIALS, elems, T + R + C + PIPE);
        else
            $fdisplay(fd, "FAIL  CORE=%0d G=%0d: %0d mismatches, %0d latency errors", CORE, G, errors, lat_err);
        $fclose(fd);
        $finish;
    end
endmodule
