`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// delay_line : delays a bus by DEPTH clock cycles (DEPTH = 0 is a plain wire).
// Used for the input skew of the systolic array and for the done flag.
// -----------------------------------------------------------------------------
module delay_line #(
    parameter WIDTH = 8,
    parameter DEPTH = 1
) (
    input  wire             clk,
    input  wire             rst,
    input  wire [WIDTH-1:0] d,
    output wire [WIDTH-1:0] q
);
    generate
        if (DEPTH == 0) begin : g_wire
            assign q = d;
        end else begin : g_reg
            reg [DEPTH*WIDTH-1:0] sr;
            integer s;
            always @(posedge clk) begin
                if (rst) begin
                    sr <= 0;
                end else begin
                    sr[0 +: WIDTH] <= d;
                    for (s = 1; s < DEPTH; s = s + 1)
                        sr[s*WIDTH +: WIDTH] <= sr[(s-1)*WIDTH +: WIDTH];
                end
            end
            assign q = sr[(DEPTH-1)*WIDTH +: WIDTH];
        end
    endgenerate
endmodule
