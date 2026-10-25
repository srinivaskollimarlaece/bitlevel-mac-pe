// -----------------------------------------------------------------------------
// tb_mac_signed : self-checking testbench for the two's complement MAC units.
// Designs: conventional (SIGNED = 1) and the table-based core with G = 4, 3, 2
// and G = 3 pipelined, all with SIGNED = 1.  Reference: ordinary signed * and +.
// Corner cases (most negative value, -1, mixed signs) then NRAND random vectors.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_mac_signed;
    parameter N     = 8;
    parameter K     = 8;
    parameter NRAND = 2000;
    localparam W    = 2*K + $clog2(N);
    localparam ND   = 5;

    reg              clk = 1'b0;
    reg              rst = 1'b1;
    reg              valid_in = 1'b0;
    reg  [N*K-1:0]   a, b;                     // start as x (see tb_mac.v)
    always #2 clk = ~clk;

    wire [W-1:0] c_conv, c_g4, c_g3, c_g2, c_g3p;
    wire         v_conv, v_g4, v_g3, v_g2, v_g3p;
    mac_conv #(.N(N), .K(K), .SIGNED(1))                  u_conv (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_conv), .c(c_conv));
    mac_lut  #(.N(N), .K(K), .G(4), .SIGNED(1))           u_g4   (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_g4),   .c(c_g4));
    mac_lut  #(.N(N), .K(K), .G(3), .SIGNED(1))           u_g3   (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_g3),   .c(c_g3));
    mac_lut  #(.N(N), .K(K), .G(2), .SIGNED(1))           u_g2   (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_g2),   .c(c_g2));
    mac_lut  #(.N(N), .K(K), .G(3), .PIPE(1), .SIGNED(1)) u_g3p  (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_g3p),  .c(c_g3p));

    function [W-1:0] ref_mac;                  // signed reference, W-bit two's complement
        input [N*K-1:0] x, y;
        integer m;
        reg signed [W-1:0] xe, ye, acc;
        begin
            acc = 0;
            for (m = 0; m < N; m = m + 1) begin
                xe  = $signed(x[m*K +: K]);
                ye  = $signed(y[m*K +: K]);
                acc = acc + xe * ye;
            end
            ref_mac = acc;
        end
    endfunction

    reg [W-1:0] exp1 = 0, exp2 = 0, exp3 = 0;
    reg         v1 = 0, v2 = 0, v3 = 0;
    always @(posedge clk) begin
        if (rst) begin v1 <= 0; v2 <= 0; v3 <= 0; end
        else begin
            exp1 <= ref_mac(a, b); v1 <= valid_in;
            exp2 <= exp1;          v2 <= v1;
            exp3 <= exp2;          v3 <= v2;
        end
    end

    integer checked = 0, d, t, total_err, fd;
    integer err [0:ND-1];
    initial for (d = 0; d < ND; d = d + 1) err[d] = 0;

    task check(input integer idx, input v, input [W-1:0] got, input [W-1:0] e, input ev);
        begin
            if (v !== ev || (ev && got !== e)) begin
                err[idx] = err[idx] + 1;
                if (err[idx] <= 3)
                    $display("  MISMATCH design %0d at t=%0t: got %0d, expected %0d", idx, $time, $signed(got), $signed(e));
            end
        end
    endtask

    always @(negedge clk) if (!rst) begin
        check(0, v_conv, c_conv, exp2, v2);
        check(1, v_g4,   c_g4,   exp2, v2);
        check(2, v_g3,   c_g3,   exp2, v2);
        check(3, v_g2,   c_g2,   exp2, v2);
        check(4, v_g3p,  c_g3p,  exp3, v3);
        if (v2) checked = checked + 1;
    end

    task apply(input [N*K-1:0] x, input [N*K-1:0] y);
        begin @(negedge clk); a = x; b = y; valid_in = 1'b1; end
    endtask

    function [N*K-1:0] rand_vec(input integer dummy);
        integer m;
        begin for (m = 0; m < N; m = m + 1) rand_vec[m*K +: K] = $random; end
    endfunction

    localparam [K-1:0] MINV = {1'b1, {(K-1){1'b0}}};   // -2^(K-1)
    localparam [K-1:0] MAXV = {1'b0, {(K-1){1'b1}}};   //  2^(K-1) - 1
    task report(input integer idx, input [8*28-1:0] name);
        begin
            if (err[idx] == 0) $display("  PASS  %0s", name);
            else               $display("  FAIL  %0s  (%0d mismatches)", name, err[idx]);
        end
    endtask

    initial begin
        repeat (3) @(negedge clk); rst = 1'b0;
        apply({N{MINV}}, {N{MINV}});                 // largest positive result
        apply({N{MINV}}, {N{MAXV}});                 // most negative result
        apply({N{MAXV}}, {N{MAXV}});
        apply({N*K{1'b1}}, {N*K{1'b1}});             // (-1) x (-1)
        apply({N*K{1'b1}}, {N{MAXV}});               // (-1) x max
        apply({N*K{1'b0}}, {N{MINV}});               // zero
        for (t = 0; t < NRAND; t = t + 1) apply(rand_vec(0), rand_vec(0));
        @(negedge clk); valid_in = 1'b0;
        repeat (5) @(negedge clk);

        $display("");
        $display("SIGNED: N = %0d values, K = %0d bits (two's complement), result %0d bits", N, K, W);
        $display("Results checked per design: %0d", checked);
        report(0, "Conventional MAC, signed");
        report(1, "Table core G = 4, signed");
        report(2, "Table core G = 3, signed");
        report(3, "Table core G = 2, signed");
        report(4, "G = 3 pipelined, signed");
        total_err = 0;
        for (d = 0; d < ND; d = d + 1) total_err = total_err + err[d];
        if (total_err == 0) $display("ALL SIGNED DESIGNS PASS");
        else                $display("SOME SIGNED DESIGNS FAIL");
        fd = $fopen("sim_verdict.txt", "w");
        if (total_err == 0) $fdisplay(fd, "PASS  signed MAC units, %0d results each", checked);
        else                $fdisplay(fd, "FAIL  signed MAC units, %0d mismatches", total_err);
        $fclose(fd);
        $finish;
    end
endmodule
