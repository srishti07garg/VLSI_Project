// ============================================================================
// Part III - Q2 : FPGA top for the 4-bit CLA (Part I circuit, Fig. 1(i))
// Files : top_cla4.v cla4.v fpga_common.v  + basys3.xdc
//
// MANUAL mode (default)
//   sw[3:0]  = A        sw[7:4] = B        sw[8] = Cin
//   led[3:0] = S        led[4]  = Cout     led[8] = Cin   led[15] = AUTO mode on
//   7-segment: [A] [B] [Cout] [S]   (hex)
// AUTO mode (press btnL to toggle) : the board applies a 16-vector test sequence by
//   itself, one vector every 1 us (STEP_DIV), so the outputs can be seen on an
//   oscilloscope.  The sequence contains the Part I worst-case vectors.
// Oscilloscope header JA : JA[3:0] = S[3:0], JA[4] = Cout, JA[5] = Cin (applied),
//   JA[6] = SYNC (high during vector 0 -> scope trigger), JA[7] = STEP (toggles every step)
// btnD = reset.
// The adder registers run on the 100 MHz board clock with a clock enable, so the
// result of a vector appears 2 steps after the vector is applied (input + output register).
// ============================================================================

module top_cla4 #(parameter STEP_DIV = 100) (   // 100 MHz / 100 = 1 MHz step rate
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

    wire auto;
    btn_toggle u_bl (.clk(clk), .rst(rst), .tick_1k(tick_1k), .btn(btnL), .state(auto));

    // ---------------- automatic test sequence {A, B, Cin} ----------------
    reg [3:0] idx = 4'd0;
    always @(posedge clk)
        if (rst || !auto) idx <= 4'd0;
        else if (step)    idx <= idx + 4'd1;

    reg [8:0] tv;
    always @(*) begin
        case (idx)
            4'd0:  tv = {4'b1111, 4'b0000, 1'b0};   // F+0+0 = 0_1111
            4'd1:  tv = {4'b1111, 4'b0000, 1'b1};   // F+0+1 = 1_0000  worst case (Cin 0->1)
            4'd2:  tv = {4'b1111, 4'b0000, 1'b0};   //                 worst case (Cin 1->0)
            4'd3:  tv = {4'b1111, 4'b0000, 1'b1};
            4'd4:  tv = {4'b0100, 4'b1111, 1'b0};   // 4+F+0 = 1_0011
            4'd5:  tv = {4'b0100, 4'b0011, 1'b1};   // 4+3+1 = 0_1000  multi-input worst case
            4'd6:  tv = {4'b1100, 4'b1110, 1'b0};   // C+E+0 = 1_1010  (12 + 14 = 26)
            4'd7:  tv = {4'b1000, 4'b0111, 1'b1};   // 8+7+1 = 1_0000
            4'd8:  tv = {4'b0101, 4'b1010, 1'b1};   // 5+A+1 = 1_0000
            4'd9:  tv = {4'b1111, 4'b1111, 1'b1};   // F+F+1 = 1_1111
            4'd10: tv = {4'b0000, 4'b0000, 1'b1};   // 0+0+1 = 0_0001
            4'd11: tv = {4'b1001, 4'b0110, 1'b0};   // 9+6+0 = 0_1111
            4'd12: tv = {4'b0011, 4'b0101, 1'b0};   // 3+5+0 = 0_1000
            4'd13: tv = {4'b1010, 4'b0101, 1'b0};   // A+5+0 = 0_1111
            4'd14: tv = {4'b0110, 4'b0110, 1'b1};   // 6+6+1 = 0_1101
            default: tv = {4'b0000, 4'b0000, 1'b0}; // 0
        endcase
    end

    wire [3:0] a   = auto ? tv[8:5] : sw[3:0];
    wire [3:0] b   = auto ? tv[4:1] : sw[7:4];
    wire       cin = auto ? tv[0]   : sw[8];

    // ---------------- the adder (Fig. 1(i)) ----------------
    wire [3:0] s;
    wire       cout;
    cla4_reg u_cla (.clk(clk), .rst(rst), .en(step), .A(a), .B(b), .Cin(cin), .S(s), .Cout(cout));

    // ---------------- outputs ----------------
    reg step_t = 1'b0;
    always @(posedge clk) if (step) step_t <= ~step_t;

    assign led = {auto, 6'b0, cin, 3'b0, cout, s};
    assign JA  = {step_t, (idx == 4'd0) & auto, cin, cout, s};
    assign JB  = 8'b0;
    assign dp  = 1'b1;
    sevenseg4 u_7seg (.clk(clk), .d3(a), .d2(b), .d1({3'b0, cout}), .d0(s), .seg(seg), .an(an));
endmodule
