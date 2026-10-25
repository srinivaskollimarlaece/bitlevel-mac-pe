`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// systolic_array : R x C grid of PEs for matrix multiplication (Fig. 3a of
// the base paper).
//
// One "step" delivers one N-element vector to every row and every column:
//   a_rows : vector for row r    in bits [r*N*K +: N*K]   (enters from the left)
//   b_cols : vector for column c in bits [c*N*K +: N*K]   (enters from the top)
// After T steps, PE (r, c) holds
//   result(r, c) = sum over the T steps of  a_row_r(step) . b_col_c(step)
// which is element (r, c) of the product of an R x (T*N) matrix and a
// (T*N) x C matrix.  With N = 1 this is the ordinary systolic array of Fig. 3a.
//
// The skew that a systolic array needs is added inside: row r is delayed by r
// cycles and column c by c cycles, so the user presents all rows and columns
// of a step in the same clock cycle.
//
// Protocol: pulse clear, then present T steps with in_valid = 1 and in_last = 1
// on the final step.  done pulses for one cycle when every result is complete.
// Latency from the first step to done = T + R + C (+1 when PIPE = 1) clock cycles.
// -----------------------------------------------------------------------------
module systolic_array #(
    parameter R    = 3,            // rows of PEs
    parameter C    = 3,            // columns of PEs
    parameter N    = 8,            // values per vector
    parameter K    = 8,            // word length in bits
    parameter G    = 3,            // group size of the count tables
    parameter CORE = 2,            // MAC unit used in every PE (see pe.v)
    parameter TW   = 8,            // extra accumulator bits
    parameter PIPE = 0,            // 1: pipelined table stage (CORE 2 only), +1 cycle
    parameter SIGNED = 0           // 1: two's complement operands (CORE 0 and 2)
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
    localparam VW = N*K;                       // width of one vector
    localparam AW = 2*K + $clog2(N) + TW;      // width of one result

    // Horizontal links: ah[(r*(C+1)+c)] is the vector entering PE (r, c) from the left
    // Vertical links:   bv[(r*C+c)]     is the vector entering PE (r, c) from the top
    wire [R*(C+1)*VW-1:0] ah;
    wire [R*(C+1)-1:0]    ah_v;
    wire [(R+1)*C*VW-1:0] bv;
    wire [(R+1)*C-1:0]    bv_v;

    genvar r, c;
    generate
        // Input skew for the rows (left edge)
        for (r = 0; r < R; r = r + 1) begin : g_row_skew
            delay_line #(.WIDTH(VW + 1), .DEPTH(r)) u_skew (
                .clk(clk), .rst(rst),
                .d({in_valid, a_rows[r*VW +: VW]}),
                .q({ah_v[r*(C+1)], ah[r*(C+1)*VW +: VW]})
            );
        end
        // Input skew for the columns (top edge)
        for (c = 0; c < C; c = c + 1) begin : g_col_skew
            delay_line #(.WIDTH(VW + 1), .DEPTH(c)) u_skew (
                .clk(clk), .rst(rst),
                .d({in_valid, b_cols[c*VW +: VW]}),
                .q({bv_v[c], bv[c*VW +: VW]})
            );
        end
        // The grid of PEs
        for (r = 0; r < R; r = r + 1) begin : g_r
            for (c = 0; c < C; c = c + 1) begin : g_c
                pe #(.N(N), .K(K), .G(G), .CORE(CORE), .TW(TW), .PIPE(PIPE), .SIGNED(SIGNED)) u_pe (
                    .clk        (clk),
                    .rst        (rst),
                    .clear      (clear),
                    .a_valid_in (ah_v[r*(C+1) + c]),
                    .a_in       (ah[(r*(C+1) + c)*VW +: VW]),
                    .b_valid_in (bv_v[r*C + c]),
                    .b_in       (bv[(r*C + c)*VW +: VW]),
                    .a_valid_out(ah_v[r*(C+1) + c + 1]),
                    .a_out      (ah[(r*(C+1) + c + 1)*VW +: VW]),
                    .b_valid_out(bv_v[(r+1)*C + c]),
                    .b_out      (bv[((r+1)*C + c)*VW +: VW]),
                    .acc        (result[(r*C + c)*AW +: AW])
                );
            end
        end
    endgenerate

    // done: the last step reaches PE (R-1, C-1) after (R-1)+(C-1) cycles,
    // the MAC core takes 2 cycles (3 with PIPE = 1) and the accumulator 1 cycle.
    delay_line #(.WIDTH(1), .DEPTH(R + C + 1 + PIPE)) u_done (
        .clk(clk), .rst(rst), .d(in_valid & in_last), .q(done)
    );
endmodule
