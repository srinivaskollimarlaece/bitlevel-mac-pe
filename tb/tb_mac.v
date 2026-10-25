// -----------------------------------------------------------------------------
// tb_mac : self-checking testbench for all MAC variants.
// Every design receives the same inputs.  A behavioural reference model
// (ordinary * and +) gives the expected result two clock cycles later.
// Corner cases first, then NRAND random vectors.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_mac;
    parameter N     = 8;
    parameter K     = 8;
    parameter NRAND = 2000;
    localparam W    = 2*K + $clog2(N);
    localparam ND   = 8;                       // number of designs under test

    reg              clk = 1'b0;
    reg              rst = 1'b1;
    reg              valid_in = 1'b0;
    reg  [N*K-1:0]   a, b;                     // start as x, so the first vector is an event for every always @*

    always #2 clk = ~clk;                      // 4 ns period = 250 MHz

    wire [W-1:0] c_conv, c_pure, c_ac, c_all, c_g3, c_g2, c_bram, c_g3p;
    wire         v_conv, v_pure, v_ac, v_all, v_g3, v_g2, v_bram, v_g3p;

    mac_conv    #(.N(N), .K(K))          u_conv (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_conv), .c(c_conv));
    mac_pure    #(.N(N), .K(K))          u_pure (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_pure), .c(c_pure));
    mac_lut     #(.N(N), .K(K), .G(4))   u_ac   (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_ac),   .c(c_ac));
    mac_swapall #(.N(N), .K(K), .G(4))   u_all  (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_all),  .c(c_all));
    mac_lut     #(.N(N), .K(K), .G(3))   u_g3   (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_g3),   .c(c_g3));
    mac_lut     #(.N(N), .K(K), .G(2))   u_g2   (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_g2),   .c(c_g2));
    mac_bram    #(.N(N), .K(K), .G(4))   u_bram (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_bram), .c(c_bram));

    mac_lut     #(.N(N), .K(K), .G(3), .PIPE(1)) u_g3p (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_g3p), .c(c_g3p));

    // Behavioural reference model
    function [W-1:0] ref_mac;
        input [N*K-1:0] x, y;
        integer m;
        reg [W-1:0] xe, ye;
        begin
            ref_mac = 0;
            for (m = 0; m < N; m = m + 1) begin
                xe = x[m*K +: K];
                ye = y[m*K +: K];
                ref_mac = ref_mac + xe * ye;
            end
        end
    endfunction

    // Expected result, delayed by the 2-cycle latency of the designs
    // (exp3 / v3: 3-cycle latency of the pipelined G = 3 design)
    reg [W-1:0] exp1 = 0, exp2 = 0, exp3 = 0;
    reg         v1 = 1'b0, v2 = 1'b0, v3 = 1'b0;
    always @(posedge clk) begin
        if (rst) begin
            v1 <= 1'b0; v2 <= 1'b0; v3 <= 1'b0;
        end else begin
            exp1 <= ref_mac(a, b);  v1 <= valid_in;
            exp2 <= exp1;           v2 <= v1;
            exp3 <= exp2;           v3 <= v2;
        end
    end

    integer checked = 0;
    integer err [0:ND-1];
    integer d;
    initial for (d = 0; d < ND; d = d + 1) err[d] = 0;

    task check;
        input integer   idx;
        input           v;
        input [W-1:0]   got;
        begin
            if (v !== v2 || (v2 && got !== exp2)) begin
                err[idx] = err[idx] + 1;
                if (err[idx] <= 3)
                    $display("  MISMATCH design %0d at t=%0t: got %0d, expected %0d (valid %b, expected valid %b)",
                             idx, $time, got, exp2, v, v2);
            end
        end
    endtask

    task check3;
        input integer   idx;
        input           v;
        input [W-1:0]   got;
        begin
            if (v !== v3 || (v3 && got !== exp3)) begin
                err[idx] = err[idx] + 1;
                if (err[idx] <= 3)
                    $display("  MISMATCH design %0d at t=%0t: got %0d, expected %0d (valid %b, expected valid %b)",
                             idx, $time, got, exp3, v, v3);
            end
        end
    endtask

    // Compare on the falling edge, when all outputs are stable
    always @(negedge clk) begin
        if (!rst) begin
            check(0, v_conv, c_conv);
            check(1, v_pure, c_pure);
            check(2, v_ac,   c_ac);
            check(3, v_all,  c_all);
            check(4, v_g3,   c_g3);
            check(5, v_g2,   c_g2);
            check(6, v_bram, c_bram);
            check3(7, v_g3p, c_g3p);
            if (v2) checked = checked + 1;
        end
    end

    task apply;
        input [N*K-1:0] x, y;
        begin
            @(negedge clk);
            a = x; b = y; valid_in = 1'b1;
        end
    endtask

    function [N*K-1:0] rand_vec;
        input integer dummy;
        integer m;
        begin
            for (m = 0; m < N; m = m + 1)
                rand_vec[m*K +: K] = $random;
        end
    endfunction

    task report;
        input integer     idx;
        input [8*24-1:0]  name;
        begin
            if (err[idx] == 0) $display("  PASS  %0s", name);
            else               $display("  FAIL  %0s  (%0d mismatches)", name, err[idx]);
        end
    endtask

    integer t, total_err, fd;
    initial begin
        repeat (3) @(negedge clk);
        rst = 1'b0;

        // Corner cases
        apply({N*K{1'b0}}, {N*K{1'b0}});                 // all zeros
        apply({N*K{1'b1}}, {N*K{1'b1}});                 // all maximum: largest result
        apply({N*K{1'b1}}, {N*K{1'b0}});                 // one side zero
        apply({N*K{1'b0}}, {N*K{1'b1}});
        apply({(N*K/2){2'b01}}, {(N*K/2){2'b10}});       // alternating bits
        apply({(N*K/2){2'b10}}, {(N*K/2){2'b10}});
        apply({{(N*K-1){1'b0}}, 1'b1}, {N*K{1'b1}});     // single 1 in the lowest bit
        apply({1'b1, {(N*K-1){1'b0}}}, {N*K{1'b1}});     // single 1 in the highest bit

        // Random vectors
        for (t = 0; t < NRAND; t = t + 1)
            apply(rand_vec(0), rand_vec(0));

        @(negedge clk); valid_in = 1'b0;
        repeat (4) @(negedge clk);

        $display("");
        $display("N = %0d values per vector, K = %0d bits, result width = %0d bits", N, K, W);
        $display("Results checked per design: %0d", checked);
        report(0, "Conventional MAC");
        report(1, "Pure digital");
        report(2, "Swap A&C (G = 4)");
        report(3, "Swap All (G = 4)");
        report(4, "Proposed, G = 3");
        report(5, "Proposed, G = 2");
        report(6, "Block RAM tables, G = 4");
        report(7, "Proposed, G = 3, piped");
        total_err = 0;
        for (d = 0; d < ND; d = d + 1) total_err = total_err + err[d];
        if (total_err == 0) $display("ALL DESIGNS PASS");
        else                $display("SOME DESIGNS FAIL");
        // one-line verdict file, read by scripts/run_sim.tcl
        fd = $fopen("sim_verdict.txt", "w");
        if (total_err == 0) $fdisplay(fd, "PASS  %0d results checked for each of %0d designs, 0 mismatches", checked, ND);
        else                $fdisplay(fd, "FAIL  %0d mismatches in total", total_err);
        $fclose(fd);
        $finish;
    end
endmodule
