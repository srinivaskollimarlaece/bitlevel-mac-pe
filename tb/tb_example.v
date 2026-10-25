// -----------------------------------------------------------------------------
// tb_example : the worked example of the project note, run on the real RTL.
//   A = (5, 3, 10, 12),  B = (6, 9, 3, 5),  4 values of 4 bits
//   Expected result: 5*6 + 3*9 + 10*3 + 12*5 = 147
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_example;
    localparam N = 4;
    localparam K = 4;
    localparam W = 2*K + $clog2(N);

    reg            clk = 1'b0, rst = 1'b1, valid_in = 1'b0;
    reg  [N*K-1:0] a = 0, b = 0;
    always #2 clk = ~clk;

    wire [W-1:0] c_conv, c_pure, c_ac, c_all, c_g2, c_bram;
    wire         v_conv, v_pure, v_ac, v_all, v_g2, v_bram;

    mac_conv    #(.N(N), .K(K))        u_conv (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_conv), .c(c_conv));
    mac_pure    #(.N(N), .K(K))        u_pure (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_pure), .c(c_pure));
    mac_lut     #(.N(N), .K(K), .G(4)) u_ac   (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_ac),   .c(c_ac));
    mac_swapall #(.N(N), .K(K), .G(4)) u_all  (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_all),  .c(c_all));
    mac_lut     #(.N(N), .K(K), .G(2)) u_g2   (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_g2),   .c(c_g2));
    mac_bram    #(.N(N), .K(K), .G(4)) u_bram (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_bram), .c(c_bram));

    integer cycles, fd;
    reg     ok;
    initial begin
        repeat (3) @(negedge clk);
        rst = 1'b0;
        @(negedge clk);
        // element m occupies bits [m*K +: K]; element 1 is the lowest
        a = {4'd12, 4'd10, 4'd3, 4'd5};
        b = {4'd5,  4'd3,  4'd9, 4'd6};
        valid_in = 1'b1;
        @(negedge clk);
        valid_in = 1'b0;
        cycles = 1;
        while (!v_conv) begin @(negedge clk); cycles = cycles + 1; end
        $display("");
        $display("Worked example: A = (5, 3, 10, 12), B = (6, 9, 3, 5), expected 147");
        $display("  Conventional MAC          : %0d", c_conv);
        $display("  Pure digital              : %0d", c_pure);
        $display("  Swap A&C (4-bit groups)   : %0d", c_ac);
        $display("  Swap All (4-bit groups)   : %0d", c_all);
        $display("  Proposed (2-bit groups)   : %0d", c_g2);
        $display("  Block RAM tables          : %0d", c_bram);
        $display("  Latency                   : %0d clock cycles", cycles);
        ok = (c_conv == 147 && c_pure == 147 && c_ac == 147 && c_all == 147 && c_g2 == 147 && c_bram == 147
              && v_pure && v_ac && v_all && v_g2 && v_bram);
        if (ok) $display("EXAMPLE PASS");
        else    $display("EXAMPLE FAIL");
        // one-line verdict file, read by scripts/run_sim.tcl
        fd = $fopen("sim_verdict.txt", "w");
        if (ok) $fdisplay(fd, "PASS  worked example: every design gives 147, latency %0d clock cycles", cycles);
        else    $fdisplay(fd, "FAIL  worked example");
        $fclose(fd);
        $finish;
    end
endmodule
