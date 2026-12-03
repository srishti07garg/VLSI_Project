// ============================================================================
// Part III - Q2 : FPGA top for the SIMD-reconfigurable 8-bit adder (Part II)
// Files : top_simd8.v simd8.v cla4.v fpga_common.v  + basys3.xdc
//
// MANUAL mode (default)
//   sw[7:0]  = A          sw[15:8] = B
//   btnU     = toggle Cin           btnC = toggle SIMD_MODE (0 = 8-bit, 1 = 2 x 4-bit)
//   led[7:0] = S          led[8]  = Cout (C8)     led[9] = Cout0 (C4 of lower lane)
//   led[13]  = Cin        led[14] = SIMD_MODE     led[15] = AUTO mode on
//   7-segment: [mode: 8 or 4] [Cout] [S high nibble] [S low nibble]
// AUTO mode (press btnL to toggle): a 16-vector sequence from Part II is applied,
//   one vector every 1 us, each vector in mode 0 and in mode 1 -> oscilloscope test.
// Oscilloscope headers
//   JA[7:0] = S[7:0]
//   JB[0] = Cout (C8)   JB[1] = Cout0   JB[2] = Cin (applied)   JB[3] = SIMD_MODE (applied)
//   JB[4] = STEP (toggles every step)   JB[5] = SYNC (high during vector 0 -> scope trigger)
// btnD = reset.   Result of a vector appears 2 steps after it is applied.
// ============================================================================

module top_simd8 #(parameter STEP_DIV = 100) (  // 100 MHz / 100 = 1 MHz step rate
    input         clk,
    input  [15:0] sw,
    input         btnC, btnU, btnL, btnR, btnD,
    output [15:0] led,
    output [6:0]  seg,
    output        dp,
    output [3:0]  an,
    output [7:0]  JA,
    output [7:0]  JB
);
    // ---------------- reset, ticks, buttons ----------------
    reg [1:0] rst_s = 2'b11;
    always @(posedge clk) rst_s <= {rst_s[0], btnD};
    wire rst = rst_s[1];

    wire tick_1k, step;
    tick_gen #(.DIV(100000))   u_t1k  (.clk(clk), .rst(rst), .tick(tick_1k));
    tick_gen #(.DIV(STEP_DIV)) u_step (.clk(clk), .rst(rst), .tick(step));

    wire cin_m, mode_m, auto;
    btn_toggle u_bu (.clk(clk), .rst(rst), .tick_1k(tick_1k), .btn(btnU), .state(cin_m));
    btn_toggle u_bc (.clk(clk), .rst(rst), .tick_1k(tick_1k), .btn(btnC), .state(mode_m));
    btn_toggle u_bl (.clk(clk), .rst(rst), .tick_1k(tick_1k), .btn(btnL), .state(auto));

    // ---------------- automatic test sequence {SIMD_MODE, Cin, B, A} ----------------
    reg [3:0] idx = 4'd0;
    always @(posedge clk)
        if (rst || !auto) idx <= 4'd0;
        else if (step)    idx <= idx + 4'd1;

    reg [17:0] tv;
    always @(*) begin
        case (idx)                                    //  expected  S   Cout Cout0
            4'd0:  tv = {1'b0, 1'b1, 8'h00, 8'hFF};   // m0 FF+00+1 -> 00  1  1  (Q4a worst case)
            4'd1:  tv = {1'b1, 1'b1, 8'h00, 8'hFF};   // m1 FF+00+1 -> F0  0  1  (carry gated)
            4'd2:  tv = {1'b0, 1'b0, 8'h01, 8'h0F};   // m0 0F+01   -> 10  0  1
            4'd3:  tv = {1'b1, 1'b0, 8'h01, 8'h0F};   // m1 0F+01   -> 00  0  1
            4'd4:  tv = {1'b0, 1'b0, 8'h95, 8'h7A};   // m0 7A+95   -> 0F  1  0
            4'd5:  tv = {1'b1, 1'b0, 8'h95, 8'h7A};   // m1 7A+95   -> 0F  1  0
            4'd6:  tv = {1'b0, 1'b1, 8'h88, 8'h88};   // m0 88+88+1 -> 11  1  1
            4'd7:  tv = {1'b1, 1'b1, 8'h88, 8'h88};   // m1 88+88+1 -> 01  1  1
            4'd8:  tv = {1'b0, 1'b0, 8'hA5, 8'h5A};   // m0 5A+A5   -> FF  0  0
            4'd9:  tv = {1'b0, 1'b0, 8'h01, 8'hFF};   // m0 FF+01   -> 00  1  1  (multi-input worst case)
            4'd10: tv = {1'b0, 1'b1, 8'h5A, 8'h3C};   // m0 3C+5A+1 -> 97  0  1
            4'd11: tv = {1'b1, 1'b1, 8'h5A, 8'h3C};   // m1 3C+5A+1 -> 87  0  1
            4'd12: tv = {1'b0, 1'b1, 8'h01, 8'hFE};   // m0 FE+01+1 -> 00  1  1
            4'd13: tv = {1'b1, 1'b1, 8'h01, 8'hFE};   // m1 FE+01+1 -> F0  0  1
            4'd14: tv = {1'b1, 1'b0, 8'h66, 8'h99};   // m1 99+66   -> FF  0  0
            default: tv = {1'b0, 1'b0, 8'h00, 8'h00}; // m0 00+00   -> 00  0  0
        endcase
    end

    wire [7:0] a    = auto ? tv[7:0]  : sw[7:0];
    wire [7:0] b    = auto ? tv[15:8] : sw[15:8];
    wire       cin  = auto ? tv[16]   : cin_m;
    wire       mode = auto ? tv[17]   : mode_m;

    // ---------------- the SIMD adder ----------------
    wire [7:0] s;
    wire       cout, cout0;
    simd8_reg u_add (.clk(clk), .rst(rst), .en(step), .A(a), .B(b), .Cin(cin), .simd_mode(mode),
                     .S(s), .Cout(cout), .Cout0(cout0));

    // ---------------- outputs ----------------
    reg step_t = 1'b0;
    always @(posedge clk) if (step) step_t <= ~step_t;

    assign led = {auto, mode, cin, 3'b0, cout0, cout, s};
    assign JA  = s;
    assign JB  = {2'b0, (idx == 4'd0) & auto, step_t, mode, cin, cout0, cout};
    assign dp  = 1'b1;
    sevenseg4 u_7seg (.clk(clk), .d3(mode ? 4'h4 : 4'h8), .d2({3'b0, cout}),
                      .d1(s[7:4]), .d0(s[3:0]), .seg(seg), .an(an));
endmodule
