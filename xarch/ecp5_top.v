// ecp5_top: pin-limited wrapper for place-and-route on a Lattice ECP5.
// Operands arrive serially into shift registers (flip-flops only, no LUTs),
// so every design sees the same registered inputs as in pe_wrap; the
// accumulator is brought out on pins. Identical for all variants.
module ecp5_top #(parameter N=16, K=8, G=3, CORE=2, PIPE=0, SIGNED=0, TW=8) (
    input  wire clk, input wire rst, input wire clear, input wire valid,
    input  wire sin_a, input wire sin_b,
    output wire [2*K+$clog2(N)+TW-1:0] acc
);
    reg [N*K-1:0] sa, sb;
    always @(posedge clk) begin sa <= {sa[N*K-2:0], sin_a}; sb <= {sb[N*K-2:0], sin_b}; end
    wire [N*K-1:0] ao, bo; wire av, bv;
    pe_wrap #(.N(N),.K(K),.G(G),.CORE(CORE),.TW(TW),.PIPE(PIPE),.SIGNED(SIGNED)) u (
        .clk(clk), .rst(rst), .clear(clear), .a_valid_in(valid), .a_in(sa), .b_valid_in(valid), .b_in(sb),
        .a_valid_out(av), .a_out(ao), .b_valid_out(bv), .b_out(bo), .acc(acc));
endmodule
