// -----------------------------------------------------------------------------
// tb_wave_pe : waveform testbench for the thesis figures.
// Three MAC cores receive the same three vectors of four 4-bit values:
//     conventional (2-cycle latency), proposed G = 3 (2 cycles),
//     proposed G = 3 with pipelined Stage 1 (3 cycles).
// Vector 1 is the worked example of the note: 5*6 + 3*9 + 10*3 + 12*5 = 147.
// Open the waveform in the Vivado simulator (or GTKWave: wave_pe.vcd) and add
// clk, valid_in, a, b and the valid / c outputs of the three cores.
// Every clock cycle is also printed as one line, from which the note's
// waveform figure is drawn.
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_wave_pe;
    localparam N = 4, K = 4;
    localparam W = 2*K + $clog2(N);
    reg            clk = 1'b0, rst = 1'b1, valid_in = 1'b0;
    reg  [N*K-1:0] a = 0, b = 0;
    wire [W-1:0]   c_conv, c_g3, c_g3p;
    wire           v_conv, v_g3, v_g3p;
    always #2 clk = ~clk;          // 4 ns clock

    mac_conv #(.N(N), .K(K))                  u_conv (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_conv), .c(c_conv));
    mac_lut  #(.N(N), .K(K), .G(3), .PIPE(0)) u_g3   (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_g3),   .c(c_g3));
    mac_lut  #(.N(N), .K(K), .G(3), .PIPE(1)) u_g3p  (.clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(v_g3p),  .c(c_g3p));

    integer cyc = 0;
    always @(posedge clk) begin
        #1;   // after the clock edge, when the registers have their new values
        $display("W %0d %b %0d,%0d,%0d,%0d %0d,%0d,%0d,%0d %b %0d %b %0d %b %0d", cyc, valid_in,
                 a[0+:4], a[4+:4], a[8+:4], a[12+:4], b[0+:4], b[4+:4], b[8+:4], b[12+:4],
                 v_conv, c_conv, v_g3, c_g3, v_g3p, c_g3p);
        cyc = cyc + 1;
    end

    task apply(input [3:0] a0, a1, a2, a3, b0, b1, b2, b3);
        begin
            @(negedge clk);
            a = {a3, a2, a1, a0}; b = {b3, b2, b1, b0}; valid_in = 1'b1;
        end
    endtask

    initial begin
        $dumpfile("wave_pe.vcd");
        $dumpvars(0, tb_wave_pe);
        repeat (2) @(negedge clk); rst = 1'b0;
        apply(5, 3, 10, 12,   6, 9, 3, 5);      // 147
        apply(1, 2, 3, 4,     4, 3, 2, 1);      // 20
        apply(15, 15, 15, 15, 15, 15, 15, 15);  // 900
        @(negedge clk); valid_in = 1'b0; a = 0; b = 0;
        repeat (5) @(negedge clk);
        $finish;
    end
endmodule
