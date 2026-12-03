// ============================================================================
// Part III - Q1 : 4-bit Carry Look-Ahead adder, behavioural description
//
//   g_i = a_i . b_i          (generate)
//   p_i = a_i ^ b_i          (propagate)
//   c_(i+1) = g_i + p_i . c_i, expanded so that every carry depends only on
//   g, p and Cin (no ripple):
//   c1 = g0 + p0 c0
//   c2 = g1 + p1 g0 + p1 p0 c0
//   c3 = g2 + p2 g1 + p2 p1 g0 + p2 p1 p0 c0
//   c4 = G + P c0  with  G = g3 + p3 g2 + p3 p2 g1 + p3 p2 p1 g0 ,  P = p3 p2 p1 p0
//   s_i = p_i ^ c_i
//
// cla4      : combinational adder (Fig. 1(ii) : P/G block -> CLA block -> sum block)
// cla4_reg  : complete circuit of Fig. 1(i) with input and output registers
// ============================================================================

module cla4 (
    input      [3:0] A,
    input      [3:0] B,
    input            Cin,
    output reg [3:0] S,
    output reg       Cout,
    output reg       Gout,      // group generate  (used when CLAs are cascaded)
    output reg       Pout       // group propagate
);
    reg [3:0] g, p;
    reg       c1, c2, c3;

    always @(*) begin
        // ---- propagate & generate block ----
        g = A & B;
        p = A ^ B;

        // ---- carry look-ahead block ----
        c1   = g[0] | (p[0] & Cin);
        c2   = g[1] | (p[1] & g[0]) | (p[1] & p[0] & Cin);
        c3   = g[2] | (p[2] & g[1]) | (p[2] & p[1] & g[0]) | (p[2] & p[1] & p[0] & Cin);
        Gout = g[3] | (p[3] & g[2]) | (p[3] & p[2] & g[1]) | (p[3] & p[2] & p[1] & g[0]);
        Pout = p[3] & p[2] & p[1] & p[0];
        Cout = Gout | (Pout & Cin);

        // ---- sum block ----
        S = p ^ {c3, c2, c1, Cin};
    end
endmodule


// ----------------------------------------------------------------------------
// Fig. 1(i): inputs are registered on a rising clock edge, the result is
// registered on the next rising edge  ->  latency = 1 clock cycle after capture.
// 'en' is a clock enable (tie to 1 in simulation; used on the FPGA to slow the
// adder down so the outputs can be seen on an oscilloscope).
// ----------------------------------------------------------------------------
module cla4_reg (
    input            clk,
    input            rst,       // synchronous, active high
    input            en,
    input      [3:0] A,
    input      [3:0] B,
    input            Cin,
    output reg [3:0] S,
    output reg       Cout
);
    reg  [3:0] a_q, b_q;
    reg        cin_q;
    wire [3:0] s_d;
    wire       cout_d;

    // input registers
    always @(posedge clk) begin
        if (rst)     begin a_q <= 4'd0; b_q <= 4'd0; cin_q <= 1'b0; end
        else if (en) begin a_q <= A;    b_q <= B;    cin_q <= Cin;  end
    end

    cla4 u_cla (.A(a_q), .B(b_q), .Cin(cin_q), .S(s_d), .Cout(cout_d), .Gout(), .Pout());

    // output registers
    always @(posedge clk) begin
        if (rst)     begin S <= 4'd0; Cout <= 1'b0;   end
        else if (en) begin S <= s_d;  Cout <= cout_d; end
    end
endmodule
