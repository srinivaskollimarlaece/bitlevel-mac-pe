`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// shift_rom : look-up table of the "Swap All" variant of the base paper.
// It stores the bit-count already shifted by SH = i + j, so it replaces the
// AND gates, the bit-count and the bit-shift.  Every word is W bits wide.
// -----------------------------------------------------------------------------
module shift_rom #(
    parameter G  = 4,          // group size in bits
    parameter SH = 0,          // shift built into the table (i + j)
    parameter W  = 19          // word width = width of the final result
) (
    input  wire [2*G-1:0] addr,
    output wire [W-1:0]   data
);
    localparam DEPTH = 1 << (2*G);

    function [W-1:0] popc_and_shift;
        input [2*G-1:0] n;
        integer t;
        begin
            popc_and_shift = 0;
            for (t = 0; t < G; t = t + 1)
                popc_and_shift = popc_and_shift + (n[t] & n[t+G]);
            popc_and_shift = popc_and_shift << SH;
        end
    endfunction

    reg [W-1:0] rom [0:DEPTH-1];
    integer n;
    initial begin
        for (n = 0; n < DEPTH; n = n + 1)
            rom[n] = popc_and_shift(n);
    end

    assign data = rom[addr];
endmodule
