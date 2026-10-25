`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// array_wrap : timing wrapper for the systolic array.  Use this as the top
// module for out-of-context synthesis and implementation in Vivado.
// Every input passes through a register first, so all timing paths are
// register to register.  The wrapper adds (R + C)*N*K + 4 flip-flops and no
// LUTs, and one clock cycle of latency.
// -----------------------------------------------------------------------------
module array_wrap #(
    parameter R    = 3,
    parameter C    = 3,
    parameter N    = 8,
    parameter K    = 8,
    parameter G    = 3,
    parameter CORE = 2,
    parameter TW   = 8,
    parameter PIPE = 0,
    parameter SIGNED = 0
) (
    input  wire                                        clk,
    input  wire                                        rst,
    input  wire                                        clear,
    input  wire                                        in_valid,
    input  wire                                        in_last,
    input  wire [R*N*K-1:0]                            a_rows,
    input  wire [C*N*K-1:0]                            b_cols,
    output wire                                        done,
    output wire [R*C*(2*K+$clog2(N)+TW)-1:0]           result
);
    reg               rst_r, clear_r, in_valid_r, in_last_r;
    reg [R*N*K-1:0]   a_rows_r;
    reg [C*N*K-1:0]   b_cols_r;

    always @(posedge clk) begin
        rst_r      <= rst;
        clear_r    <= clear;
        in_valid_r <= in_valid;
        in_last_r  <= in_last;
        a_rows_r   <= a_rows;
        b_cols_r   <= b_cols;
    end

    systolic_array #(.R(R), .C(C), .N(N), .K(K), .G(G), .CORE(CORE), .TW(TW), .PIPE(PIPE), .SIGNED(SIGNED)) u_array (
        .clk     (clk),
        .rst     (rst_r),
        .clear   (clear_r),
        .in_valid(in_valid_r),
        .in_last (in_last_r),
        .a_rows  (a_rows_r),
        .b_cols  (b_cols_r),
        .done    (done),
        .result  (result)
    );
endmodule
