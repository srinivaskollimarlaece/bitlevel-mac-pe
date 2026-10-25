// -----------------------------------------------------------------------------
// tb_power_pe : activity testbench for power estimation of one PE.
// It drives the routed netlist of pe_wrap (written by Vivado with
// write_verilog -mode funcsim) with a new pair of random vectors on every
// clock cycle and clears the accumulator every STEPS cycles.  The simulator
// records the switching activity of every net in a SAIF file, which Vivado
// then reads (read_saif) to replace its default toggle-rate guesses.
// scripts/run_impl.tcl compiles and runs this automatically when DO_SAIF = 1.
// With +define+RTL it drives the RTL instead (used only to check this file).
// -----------------------------------------------------------------------------
`timescale 1ns/1ps
module tb_power_pe;
    parameter N         = 8;
    parameter K         = 8;
    parameter TW        = 8;
    parameter PERIOD_PS = 4000;     // clock period in ps, same as the constraint
    parameter STEPS     = 16;       // accumulation steps between two clears
    localparam AW = 2*K + $clog2(N) + TW;

    reg              clk = 1'b0;
    reg              rst = 1'b1;
    reg              clear = 1'b0;
    reg              a_valid = 1'b0, b_valid = 1'b0;
    reg  [N*K-1:0]   a = 0, b = 0;
    wire             a_valid_out, b_valid_out;
    wire [N*K-1:0]   a_out, b_out;
    wire [AW-1:0]    acc;

    always #(PERIOD_PS / 2000.0) clk = ~clk;

`ifdef RTL
    pe_wrap #(.N(N), .K(K), .TW(TW)) dut (
`else
    pe_wrap dut (
`endif
        .clk(clk), .rst(rst), .clear(clear),
        .a_valid_in(a_valid), .a_in(a), .b_valid_in(b_valid), .b_in(b),
        .a_valid_out(a_valid_out), .a_out(a_out),
        .b_valid_out(b_valid_out), .b_out(b_out), .acc(acc));

    integer m, cyc;
    initial begin
        // 30 cycles of reset: longer than the 100 ns global reset of the netlist
        repeat (30) @(negedge clk);
        rst = 1'b0;
        cyc = 0;
        forever begin
            @(negedge clk);
            for (m = 0; m < N*K; m = m + 32) begin
                a[m +: 32] = $random;
                b[m +: 32] = $random;
            end
            a_valid = 1'b1;
            b_valid = 1'b1;
            clear   = (cyc % STEPS) == 0;
            cyc = cyc + 1;
        end
    end
endmodule
