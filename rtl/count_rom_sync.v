`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// count_rom_sync : the same table as count_rom, but with a clocked read so
// that the tool can place it in block RAM (Modification 1).
// The registered output takes the place of the pipeline register.
// -----------------------------------------------------------------------------
module count_rom_sync #(
    parameter G  = 4,
    parameter CW = 3
) (
    input  wire           clk,
    input  wire [2*G-1:0] addr,
    output reg  [CW-1:0]  count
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

    (* rom_style = "block" *) reg [CW-1:0] rom [0:DEPTH-1];
    integer n;
    initial begin
        for (n = 0; n < DEPTH; n = n + 1)
            rom[n] = popc_and(n);
    end

    always @(posedge clk)
        count <= rom[addr];
endmodule
