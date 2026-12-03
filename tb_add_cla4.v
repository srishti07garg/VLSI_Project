// ============================================================================
// Part III : 4-bit CLA (Part I) - add two numbers of your choice
//
//   iverilog -o tb_add_cla4 tb_add_cla4.v cla4.v
//   vvp tb_add_cla4 +A=12 +B=14              (A, B = 0..15, decimal)
//   vvp tb_add_cla4 +A=0xF +B=0x0 +CIN=1     (hex with 0x, carry in)
//   gtkwave tb_add_cla4.vcd tb_add_cla4.gtkw
//
// Registered circuit of Fig. 1(i), 100 MHz clock: the numbers are applied at
// 10 ns, captured at the 15 ns edge, and the sum is on the outputs after the
// 25 ns edge.
// ============================================================================
`timescale 1ns/1ps

module tb_add_cla4;
    reg        clk = 1'b0, rst = 1'b1;
    reg  [3:0] A = 4'd0, B = 4'd0;
    reg        Cin = 1'b0;
    wire [3:0] S;
    wire       Cout;
    always #5 clk = ~clk;

    cla4_reg dut (.clk(clk), .rst(rst), .en(1'b1), .A(A), .B(B), .Cin(Cin), .S(S), .Cout(Cout));

    integer a_in, b_in, c_in;

    // accepts decimal (12) or hex with 0x prefix (0xC)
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
        a_in = getnum("A", 12);
        b_in = getnum("B", 14);
        c_in = getnum("CIN", 0);
        if (a_in > 15 || b_in > 15)
            $display("NOTE: A and B must be 0..15 for the 4-bit adder; only the low 4 bits are used.");

        $dumpfile("tb_add_cla4.vcd");
        $dumpvars(0, tb_add_cla4);

        #10 rst = 1'b0;
        A = a_in[3:0]; B = b_in[3:0]; Cin = c_in[0];
        #20;                                     // rising edges at 15 ns (inputs) and 25 ns (result)

        $display("");
        $display("4-bit CLA : A = %0d (%b)   B = %0d (%b)   Cin = %b", A, A, B, B, Cin);
        $display("   %0d + %0d + %0d = %0d   ->  Cout = %b, S = %b", A, B, Cin, {Cout, S}, Cout, S);
        $display("   check: %s", ({Cout, S} == A + B + Cin) ? "CORRECT" : "WRONG");
        $display("");
        #10 $finish;
    end
endmodule
