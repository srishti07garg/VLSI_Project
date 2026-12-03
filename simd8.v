// ============================================================================
// Part III - Q1 : SIMD-reconfigurable 8-bit adder (behavioural), same structure
// as the Part-II transistor design:
//
//     CLA0 (bits 3..0) --C4_0--> carry-gating cell --Cin1--> CLA1 (bits 7..4)
//
//     Cin1 = C4_0 . ~SIMD_MODE
//     SIMD_MODE = 0 : one 8-bit adder         S[7:0] = A + B + Cin ,  Cout = C8
//     SIMD_MODE = 1 : two 4-bit adders        S[3:0] = A[3:0] + B[3:0] + Cin (carry Cout0)
//                                              S[7:4] = A[7:4] + B[7:4]       (carry Cout)
// Requires cla4.v
// ============================================================================

// carry-gating cell (INV + NAND2 + INV in the transistor design)
module carry_gate (
    input  c4,
    input  simd_mode,
    output cg
);
    assign cg = c4 & ~simd_mode;
endmodule


module simd8_adder (
    input  [7:0] A,
    input  [7:0] B,
    input        Cin,
    input        simd_mode,
    output [7:0] S,
    output       Cout,      // C8 : carry of the 8-bit add (mode 0) / of the upper lane (mode 1)
    output       Cout0      // C4 of CLA0 : carry of the lower lane (mode 1)
);
    wire c4_0, cin1;

    cla4 cla0 (.A(A[3:0]), .B(B[3:0]), .Cin(Cin),  .S(S[3:0]), .Cout(c4_0), .Gout(), .Pout());
    carry_gate gate (.c4(c4_0), .simd_mode(simd_mode), .cg(cin1));
    cla4 cla1 (.A(A[7:4]), .B(B[7:4]), .Cin(cin1), .S(S[7:4]), .Cout(Cout), .Gout(), .Pout());

    assign Cout0 = c4_0;
endmodule


// ----------------------------------------------------------------------------
// Registered version (Fig. 1(i) style): A, B, Cin and SIMD_MODE are captured on
// a rising edge, the result is registered on the next rising edge.
// ----------------------------------------------------------------------------
module simd8_reg (
    input            clk,
    input            rst,
    input            en,
    input      [7:0] A,
    input      [7:0] B,
    input            Cin,
    input            simd_mode,
    output reg [7:0] S,
    output reg       Cout,
    output reg       Cout0
);
    reg  [7:0] a_q, b_q;
    reg        cin_q, mode_q;
    wire [7:0] s_d;
    wire       cout_d, cout0_d;

    always @(posedge clk) begin
        if (rst)     begin a_q <= 8'd0; b_q <= 8'd0; cin_q <= 1'b0; mode_q <= 1'b0;      end
        else if (en) begin a_q <= A;    b_q <= B;    cin_q <= Cin;  mode_q <= simd_mode; end
    end

    simd8_adder u_add (.A(a_q), .B(b_q), .Cin(cin_q), .simd_mode(mode_q),
                       .S(s_d), .Cout(cout_d), .Cout0(cout0_d));

    always @(posedge clk) begin
        if (rst)     begin S <= 8'd0; Cout <= 1'b0;   Cout0 <= 1'b0;    end
        else if (en) begin S <= s_d;  Cout <= cout_d; Cout0 <= cout0_d; end
    end
endmodule
