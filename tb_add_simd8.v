// ============================================================================
// Part III : SIMD-reconfigurable 8-bit adder (Part II) - add two numbers of your choice
//
//   iverilog -o tb_add_simd8 tb_add_simd8.v simd8.v cla4.v
//   vvp tb_add_simd8 +A=200 +B=100                 (A, B = 0..255, 8-bit mode)
//   vvp tb_add_simd8 +A=0x7A +B=0x95 +CIN=1        (hex with 0x, carry in)
//   vvp tb_add_simd8 +A=255 +B=1 +MODE=1           (SIMD mode 1: two 4-bit additions)
//   gtkwave tb_add_simd8.vcd tb_add_simd8.gtkw
//
// Registered adder, 100 MHz clock: the numbers are applied at 10 ns, captured
// at the 15 ns edge, and the sum is on the outputs after the 25 ns edge.
// ============================================================================
`timescale 1ns/1ps

module tb_add_simd8;
    reg        clk = 1'b0, rst = 1'b1;
    reg  [7:0] A = 8'd0, B = 8'd0;
    reg        Cin = 1'b0, MODE = 1'b0;
    wire [7:0] S;
    wire       Cout, Cout0;
    always #5 clk = ~clk;

    simd8_reg dut (.clk(clk), .rst(rst), .en(1'b1), .A(A), .B(B), .Cin(Cin), .simd_mode(MODE),
                   .S(S), .Cout(Cout), .Cout0(Cout0));

    integer a_in, b_in, c_in, m_in;

    // accepts decimal (200) or hex with 0x prefix (0xC8)
    function integer getnum;
        input [8*8-1:0] name;
        input integer   dflt;
        integer v;
        begin
            getnum = dflt;
            if      ($value$plusargs({name, "=0x%h"}, v)) getnum = v;
            else if ($value$plusargs({name, "=%d"},   v)) getnum = v;
        end
    endfunction

    initial begin
        a_in = getnum("A", 200);
        b_in = getnum("B", 100);
        c_in = getnum("CIN", 0);
        m_in = getnum("MODE", 0);

        $dumpfile("tb_add_simd8.vcd");
        $dumpvars(0, tb_add_simd8);

        #10 rst = 1'b0;
        A = a_in[7:0]; B = b_in[7:0]; Cin = c_in[0]; MODE = m_in[0];
        #20;                                     // rising edges at 15 ns (inputs) and 25 ns (result)

        $display("");
        $display("SIMD adder : A = %0d (0x%h, %b)   B = %0d (0x%h, %b)   Cin = %b   SIMD_MODE = %b",
                 A, A, A, B, B, B, Cin, MODE);
        if (!MODE) begin
            $display("Mode 0 (one 8-bit addition):");
            $display("   %0d + %0d + %0d = %0d   ->  Cout = %b, S = %b (0x%h)",
                     A, B, Cin, {Cout, S}, Cout, S, S);
            $display("   check: %s", ({Cout, S} == A + B + Cin) ? "CORRECT" : "WRONG");
        end else begin
            $display("Mode 1 (two independent 4-bit additions, carry between them blocked):");
            $display("   lower lane: %0d + %0d + %0d = %0d   ->  Cout0 = %b, S[3:0] = %b",
                     A[3:0], B[3:0], Cin, {Cout0, S[3:0]}, Cout0, S[3:0]);
            $display("   upper lane: %0d + %0d     = %0d   ->  Cout  = %b, S[7:4] = %b",
                     A[7:4], B[7:4], {Cout, S[7:4]}, Cout, S[7:4]);
            $display("   check: %s", ({Cout0, S[3:0]} == A[3:0] + B[3:0] + Cin &&
                                      {Cout, S[7:4]} == A[7:4] + B[7:4]) ? "CORRECT" : "WRONG");
        end
        $display("");
        #10 $finish;
    end
endmodule
