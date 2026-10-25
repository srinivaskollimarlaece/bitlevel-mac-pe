`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// count_rom : look-up table for one group of one pair of bit planes.
//   addr  = {x, y}, where x and y are G-bit groups (x from a plane of A,
//           y from a plane of B)
//   count = number of bit positions where x and y are both 1
//         = bit-count of (x AND y), range 0..G
// The table has 2^(2G) entries.  It replaces the AND gates and the bit-count.
// Read is combinational, so the table is built from LUT logic.
// -----------------------------------------------------------------------------
module count_rom #(
    parameter G  = 4,          // group size in bits
    parameter CW = 3           // width of the count output
) (
    input  wire [2*G-1:0] addr,
    output wire [CW-1:0]  count
);
    localparam DEPTH = 1 << (2*G);

    function [CW-1:0] popc_and;
        input [2*G-1:0] n;
        integer t;
        begin
            popc_and = 0;
            for (t = 0; t < G; t = t + 1)
                popc_and = popc_and + (n[t] & n[t+G]);
        end
    endfunction

    reg [CW-1:0] rom [0:DEPTH-1];
    integer n;
    initial begin
        for (n = 0; n < DEPTH; n = n + 1)
            rom[n] = popc_and(n);
    end

    assign count = rom[addr];
endmodule
