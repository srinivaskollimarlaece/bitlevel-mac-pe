`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// shift_add : combines the merged sums S_s into the final result
//     C = sum over s of ( S_s << s ),  s = 0 .. 2K-2
// A shift by a fixed amount is only wiring, so this block is an adder tree.
// -----------------------------------------------------------------------------
module shift_add #(
    parameter N  = 8,                       // values per vector
    parameter K  = 8,                       // word length in bits
    parameter NS = 2*K-1,                   // number of shift values
    parameter SW = $clog2(N*K+1),           // width of one merged sum
    parameter W  = 2*K+$clog2(N)            // width of the result
) (
    input  wire [NS*SW-1:0] s,
    output reg  [W-1:0]     c
);
    integer k;
    reg [W-1:0] term;
    always @* begin
        c = 0;
        for (k = 0; k < NS; k = k + 1) begin
            term = s[k*SW +: SW];
            c    = c + (term << k);
        end
    end
endmodule
