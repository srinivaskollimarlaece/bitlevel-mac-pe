`timescale 1ns/1ps
// -----------------------------------------------------------------------------
// tb_wave_g3p : waveform of the pipelined G = 3 core (G3P) on the worked example
// of the paper, A = (5, 3, 10, 12), B = (6, 9, 3, 5): C = 147, followed by two
// more vectors.  N = 4 values of K = 4 bits, so each bit plane has two groups
// (3 bits + 1 bit) and every plane pair (i, j) reads two count tables.
// Signals shown by scripts/wave_g3p.tcl (Vivado simulator):
//   a0..a3, b0..b3      input operands
//   t00_q0, t00_q1      outputs of the two count tables of plane pair (0, 0)
//   t33_q0, t33_q1      the same for plane pair (3, 3)
//   p00, p33            plane-pair counts in the pipeline register (cycle 1)
//   s0 .. s6            merged sums S_s, s = i + j (cycle 2)
//   c, valid_out        MAC result (cycle 3)
// -----------------------------------------------------------------------------
module tb_wave_g3p;
    localparam N = 4, K = 4, G = 3, NG = 2, CW = 2, PW = 3, SW = 5, W = 2*K + 2;
    reg clk = 0, rst = 1, valid_in = 0;
    reg [N*K-1:0] a = 0, b = 0;
    wire valid_out; wire [W-1:0] c;
    always #5 clk = ~clk;                  // 100 MHz in the waveform

    mac_lut #(.N(N), .K(K), .G(G), .PIPE(1)) u (
        .clk(clk), .rst(rst), .valid_in(valid_in), .a(a), .b(b), .valid_out(valid_out), .c(c));

    wire [K-1:0] a0 = a[0+:K], a1 = a[K+:K], a2 = a[2*K+:K], a3 = a[3*K+:K];
    wire [K-1:0] b0 = b[0+:K], b1 = b[K+:K], b2 = b[2*K+:K], b3 = b[3*K+:K];
    // table outputs: cnt[((i*K + j)*NG + q)*CW +: CW]
    wire [CW-1:0] t00_q0 = u.cnt[((0*K+0)*NG+0)*CW +: CW], t00_q1 = u.cnt[((0*K+0)*NG+1)*CW +: CW];
    wire [CW-1:0] t33_q0 = u.cnt[((3*K+3)*NG+0)*CW +: CW], t33_q1 = u.cnt[((3*K+3)*NG+1)*CW +: CW];
    // pipeline register: plane-pair counts p_r[(i*K + j)*PW +: PW]
    wire [PW-1:0] p00 = u.g_pipe.p_r[(0*K+0)*PW +: PW], p33 = u.g_pipe.p_r[(3*K+3)*PW +: PW];
    // merged sums S_s
    wire [SW-1:0] s0 = u.s_r[0*SW+:SW], s1 = u.s_r[1*SW+:SW], s2 = u.s_r[2*SW+:SW], s3 = u.s_r[3*SW+:SW],
                  s4 = u.s_r[4*SW+:SW], s5 = u.s_r[5*SW+:SW], s6 = u.s_r[6*SW+:SW];

    task put; input [K-1:0] x0, x1, x2, x3, y0, y1, y2, y3; begin
        a = {x3, x2, x1, x0}; b = {y3, y2, y1, y0}; valid_in = 1; @(posedge clk); #1;
    end endtask
    initial begin
        repeat (2) @(posedge clk); #1 rst = 0;
        put(5, 3, 10, 12,  6, 9, 3, 5);      // worked example: C = 147
        put(1, 2, 3, 4,    1, 2, 3, 4);      // C = 30
        put(15, 15, 15, 15, 15, 15, 15, 15); // C = 900
        valid_in = 0; a = 0; b = 0;
        repeat (5) @(posedge clk);
        $finish;
    end
    always @(posedge clk) if (valid_out) $display("t = %0t ns: c = %0d", $time/1000, c);
endmodule
