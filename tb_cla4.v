// ============================================================================
// Part III - Q1 : testbench of the 4-bit CLA
//   Test 1 : exhaustive check of the combinational CLA, all 2^9 = 512 input
//            combinations, compared with A + B + Cin (and Gout / Pout).
//   Test 2 : registered circuit of Fig. 1(i), 100 MHz clock, directed vectors
//            taken from Part I (worst-case vectors, FPGA demo vector, ...).
//            A new vector is applied every cycle; its result appears on the
//            outputs 2 rising edges later (input register + output register).
// Run :  iverilog -o tb_cla4 tb_cla4.v cla4.v  &&  vvp tb_cla4   (waveform: tb_cla4.vcd)
// ============================================================================
`timescale 1ns/1ps

module tb_cla4;
    // ---------------- combinational DUT ----------------
    reg  [3:0] A, B;
    reg        Cin;
    wire [3:0] S;
    wire       Cout, Gout, Pout;
    cla4 dut (.A(A), .B(B), .Cin(Cin), .S(S), .Cout(Cout), .Gout(Gout), .Pout(Pout));

    // ---------------- registered DUT (Fig. 1(i)) ----------------
    reg        clk = 1'b0, rst = 1'b1;
    reg  [3:0] Ar, Br;
    reg        Cr;
    wire [3:0] Sr;
    wire       Coutr;
    cla4_reg rdut (.clk(clk), .rst(rst), .en(1'b1), .A(Ar), .B(Br), .Cin(Cr), .S(Sr), .Cout(Coutr));
    always #5 clk = ~clk;                       // 100 MHz

    integer i, errors, k;
    reg [4:0] expect;

    // directed vectors {A, B, Cin}
    localparam NV = 14;
    reg [8:0] vec [0:NV-1];
    reg [4:0] exp_q [0:NV+1];
    initial begin
        vec[0]  = {4'b0000, 4'b0000, 1'b0};   // reset state            -> 0_0000
        vec[1]  = {4'b1111, 4'b0000, 1'b0};   // all propagate          -> 0_1111
        vec[2]  = {4'b1111, 4'b0000, 1'b1};   // Q9 worst case: Cin 0->1 -> 1_0000 (all sum bits flip)
        vec[3]  = {4'b1111, 4'b0000, 1'b0};   //                Cin 1->0 -> 0_1111
        vec[4]  = {4'b0100, 4'b1111, 1'b0};   //                         -> 1_0011
        vec[5]  = {4'b0100, 4'b0011, 1'b1};   // Q9 multi-input worst    -> 0_1000
        vec[6]  = {4'b1100, 4'b1110, 1'b0};   // FPGA demo 12 + 14       -> 1_1010 (26)
        vec[7]  = {4'b1000, 4'b0111, 1'b1};   // 8 + 7 + 1               -> 1_0000
        vec[8]  = {4'b0101, 4'b1010, 1'b1};   //                         -> 1_0000
        vec[9]  = {4'b1111, 4'b1111, 1'b1};   // maximum                 -> 1_1111
        vec[10] = {4'b0000, 4'b0000, 1'b1};   // only carry in           -> 0_0001
        vec[11] = {4'b1001, 4'b0110, 1'b0};   //                         -> 0_1111
        vec[12] = {4'b0011, 4'b0101, 1'b0};   //                         -> 0_1000
        vec[13] = {4'b0000, 4'b0000, 1'b0};   //                         -> 0_0000
    end

    initial begin
        $dumpfile("tb_cla4.vcd");
        $dumpvars(0, tb_cla4);

        // ================= Test 1 : exhaustive =================
        errors = 0;
        for (i = 0; i < 512; i = i + 1) begin
            {A, B, Cin} = i[8:0];
            #1;
            expect = A + B + Cin;
            if ({Cout, S} !== expect ||
                Gout !== ((A + B) > 15) ||          // carry generated inside the block
                Pout !== ((A ^ B) == 4'hF)) begin   // carry-in propagated through all bits
                errors = errors + 1;
                $display("ERROR A=%b B=%b Cin=%b : got Cout,S=%b_%b G=%b P=%b  expected %b",
                         A, B, Cin, Cout, S, Gout, Pout, expect);
            end
        end
        $display("Test 1 (combinational, exhaustive): 512 vectors, %0d errors", errors);

        // ================= Test 2 : registered, 100 MHz =================
        Ar = 0; Br = 0; Cr = 0;
        repeat (2) @(posedge clk);
        @(negedge clk) rst = 1'b0;
        $display("Test 2 (registered, 100 MHz): result checked two rising edges after the vector is applied");
        $display("   A     B    Cin |  Cout S   | expected | ");
        for (k = 0; k < NV + 2; k = k + 1) begin
            @(negedge clk);
            if (k >= 2) begin
                if ({Coutr, Sr} !== exp_q[k-2]) errors = errors + 1;
                $display("  %b  %b  %b  |  %b  %b |  %b_%b  | %s",
                         vec[k-2][8:5], vec[k-2][4:1], vec[k-2][0], Coutr, Sr,
                         exp_q[k-2][4], exp_q[k-2][3:0], ({Coutr, Sr} === exp_q[k-2]) ? "PASS" : "FAIL");
            end
            if (k < NV) begin
                {Ar, Br, Cr} = vec[k];
                exp_q[k]     = vec[k][8:5] + vec[k][4:1] + vec[k][0];
            end
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d ERRORS", errors);
        #20 $finish;
    end
endmodule
