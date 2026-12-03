// ============================================================================
// Part III - Q1 : testbench of the SIMD-reconfigurable 8-bit adder
//   Test 1 : exhaustive check of the combinational adder in BOTH modes:
//            2^17 input combinations x 2 modes = 262144 vectors.
//   Test 2 : registered adder at 100 MHz with the Part-II test vectors
//            (every vector in mode 0 and then in mode 1, SIMD_MODE changes
//            every cycle).
//   Test 3 : lane isolation in mode 1 - A=FF, B=00 and Cin toggles every cycle:
//            the lower lane flips F <-> 0 but the upper lane must stay F and
//            Cout (C8) must stay 0, because the carry is gated off.
// Expected result (both modes in one formula):
//     lo = A[3:0] + B[3:0] + Cin
//     hi = A[7:4] + B[7:4] + (SIMD_MODE ? 0 : lo[4])
//     S = {hi[3:0], lo[3:0]},  Cout = hi[4],  Cout0 = lo[4]
// Run :  iverilog -o tb_simd8 tb_simd8.v simd8.v cla4.v  &&  vvp tb_simd8
// ============================================================================
`timescale 1ns/1ps

module tb_simd8;
    // ---------------- combinational DUT ----------------
    reg  [7:0] A, B;
    reg        Cin, mode;
    wire [7:0] S;
    wire       Cout, Cout0;
    simd8_adder dut (.A(A), .B(B), .Cin(Cin), .simd_mode(mode), .S(S), .Cout(Cout), .Cout0(Cout0));

    // ---------------- registered DUT ----------------
    reg        clk = 1'b0, rst = 1'b1;
    reg  [7:0] Ar, Br;
    reg        Cr, Mr;
    wire [7:0] Sr;
    wire       Coutr, Cout0r;
    simd8_reg rdut (.clk(clk), .rst(rst), .en(1'b1), .A(Ar), .B(Br), .Cin(Cr), .simd_mode(Mr),
                    .S(Sr), .Cout(Coutr), .Cout0(Cout0r));
    always #5 clk = ~clk;                       // 100 MHz

    // reference model : returns {Cout, Cout0, S}
    function [9:0] model;
        input [7:0] a, b;
        input       c, m;
        reg   [4:0] lo, hi;
        begin
            lo    = a[3:0] + b[3:0] + c;
            hi    = a[7:4] + b[7:4] + (m ? 1'b0 : lo[4]);
            model = {hi[4], lo[4], hi[3:0], lo[3:0]};
        end
    endfunction

    integer i, m, errors, k, n;
    reg [9:0] expect;

    // directed vectors {SIMD_MODE, Cin, B, A}  (Part II functional + power vectors)
    localparam NV = 30;
    reg [17:0] vec   [0:NV-1];
    reg [9:0]  exp_q [0:NV-1];
    initial begin
        // ---- Test 2 : Part-II functional vectors, each in mode 0 then mode 1 ----
        vec[0]  = {1'b0, 1'b0, 8'h01, 8'h0F};   // 0F+01      m0 -> 10
        vec[1]  = {1'b1, 1'b0, 8'h01, 8'h0F};   //            m1 -> 00, Cout0=1
        vec[2]  = {1'b0, 1'b1, 8'h00, 8'hFF};   // FF+00+1    m0 -> 00, C8=1  (Q4a worst case)
        vec[3]  = {1'b1, 1'b1, 8'h00, 8'hFF};   //            m1 -> F0, Cout0=1
        vec[4]  = {1'b0, 1'b0, 8'h95, 8'h7A};   // 7A+95      m0 -> 0F, C8=1
        vec[5]  = {1'b1, 1'b0, 8'h95, 8'h7A};   //            m1 -> 0F, C8=1
        vec[6]  = {1'b0, 1'b1, 8'h88, 8'h88};   // 88+88+1    m0 -> 11, C8=1
        vec[7]  = {1'b1, 1'b1, 8'h88, 8'h88};   //            m1 -> 01, C8=1, Cout0=1
        vec[8]  = {1'b0, 1'b1, 8'h5A, 8'h3C};   // 3C+5A+1    m0 -> 97
        vec[9]  = {1'b1, 1'b1, 8'h5A, 8'h3C};   //            m1 -> 87, Cout0=1
        vec[10] = {1'b0, 1'b1, 8'h01, 8'hFE};   // FE+01+1    m0 -> 00, C8=1
        vec[11] = {1'b1, 1'b1, 8'h01, 8'hFE};   //            m1 -> F0, Cout0=1
        vec[12] = {1'b0, 1'b0, 8'hA5, 8'h5A};   // 5A+A5      m0 -> FF
        vec[13] = {1'b0, 1'b0, 8'h01, 8'hFF};   // FF+01      m0 -> 00, C8=1  (Q3 multi-input worst case)
        vec[14] = {1'b0, 1'b1, 8'hC9, 8'h37};   // 37+C9+1    m0 -> 01, C8=1
        vec[15] = {1'b0, 1'b0, 8'h80, 8'h80};   // 80+80      m0 -> 00, C8=1
        vec[16] = {1'b0, 1'b1, 8'hF1, 8'h0F};   // 0F+F1+1    m0 -> 01, C8=1
        vec[17] = {1'b1, 1'b0, 8'h66, 8'h99};   // 99+66      m1 -> FF
        vec[18] = {1'b0, 1'b0, 8'h00, 8'h00};   // 00+00      m0 -> 00
        vec[19] = {1'b1, 1'b1, 8'hFF, 8'hFF};   // FF+FF+1    m1 -> FF, C8=1, Cout0=1
        // ---- Test 3 : lane isolation in mode 1 (A=FF, B=00, Cin toggles) ----
        for (n = 20; n < NV; n = n + 1)
            vec[n] = {1'b1, n[0], 8'h00, 8'hFF};   // m1 -> F0 (Cin=1) / FF (Cin=0), C8 always 0
    end

    initial begin
        // ================= Test 2 + 3 : registered, 100 MHz (saved to tb_simd8.vcd, 0 - 350 ns) =================
        $dumpfile("tb_simd8.vcd");
        $dumpvars(0, tb_simd8);
        errors = 0;
        A = 0; B = 0; Cin = 0; mode = 0;
        Ar = 0; Br = 0; Cr = 0; Mr = 0;
        repeat (2) @(posedge clk);
        @(negedge clk) rst = 1'b0;
        $display("Tests 2 and 3 (registered, 100 MHz)");
        $display("  mode  A    B   Cin |  S   C8 C4 | expected     |");
        for (k = 0; k < NV + 2; k = k + 1) begin
            @(negedge clk);
            if (k >= 2) begin
                if ({Coutr, Cout0r, Sr} !== exp_q[k-2]) errors = errors + 1;
                $display("   %b   %h   %h   %b  |  %h   %b  %b  |  %h  %b  %b  | %s",
                         vec[k-2][17], vec[k-2][7:0], vec[k-2][15:8], vec[k-2][16],
                         Sr, Coutr, Cout0r, exp_q[k-2][7:0], exp_q[k-2][9], exp_q[k-2][8],
                         ({Coutr, Cout0r, Sr} === exp_q[k-2]) ? "PASS" : "FAIL");
            end
            if (k < NV) begin
                {Mr, Cr, Br, Ar} = vec[k];
                exp_q[k] = model(vec[k][7:0], vec[k][15:8], vec[k][16], vec[k][17]);
            end
        end
        #20 $dumpoff;                            // stop saving: the exhaustive test is too long to view

        // ================= Test 1 : exhaustive, both modes (not saved to the VCD) =================
        for (m = 0; m < 2; m = m + 1)
            for (i = 0; i < 131072; i = i + 1) begin
                {A, B, Cin} = i[16:0];
                mode = m[0];
                #1;
                expect = model(A, B, Cin, mode);
                if ({Cout, Cout0, S} !== expect) begin
                    errors = errors + 1;
                    if (errors < 10)
                        $display("ERROR mode=%b A=%h B=%h Cin=%b : got %b_%b_%h expected %b_%b_%h",
                                 mode, A, B, Cin, Cout, Cout0, S, expect[9], expect[8], expect[7:0]);
                end
            end
        $display("Test 1 (combinational, exhaustive, both modes): 262144 vectors, %0d errors", errors);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d ERRORS", errors);
        #20 $finish;
    end
endmodule
