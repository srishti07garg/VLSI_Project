// ============================================================================
// Part III - Q2 : helper blocks shared by the two FPGA top modules
//   tick_gen   : one-clock-wide enable pulse every DIV clock cycles
//   btn_toggle : synchroniser + debouncer + toggle (push once = on, again = off)
//   sevenseg4  : 4-digit multiplexed hex display (active-low, Basys 3 style)
// ============================================================================

module tick_gen #(parameter DIV = 100) (
    input      clk,
    input      rst,
    output reg tick
);
    reg [31:0] cnt = 32'd0;
    initial tick = 1'b0;
    always @(posedge clk) begin
        if (rst || cnt == DIV - 1) cnt <= 32'd0;
        else                       cnt <= cnt + 32'd1;
        tick <= (cnt == DIV - 1) && !rst;
    end
endmodule


module btn_toggle (
    input      clk,
    input      rst,
    input      tick_1k,     // 1 kHz sampling pulse -> 1 ms debounce
    input      btn,
    output reg state
);
    reg [1:0] sync = 2'b00;
    reg       db = 1'b0, db_q = 1'b0;
    initial state = 1'b0;
    always @(posedge clk) begin
        sync <= {sync[0], btn};                 // 2-FF synchroniser
        if (tick_1k) db <= sync[1];             // sampled every 1 ms (debounced)
        db_q <= db;
        if (rst)                state <= 1'b0;
        else if (db & ~db_q)    state <= ~state; // toggle on each press
    end
endmodule


module sevenseg4 (
    input            clk,
    input      [3:0] d3, d2, d1, d0,    // hex digits, d3 = left-most
    output reg [6:0] seg,               // {g,f,e,d,c,b,a}, active low
    output reg [3:0] an                 // digit enables, active low
);
    reg [17:0] refresh = 18'd0;         // 100 MHz / 2^16 = 1.5 kHz per digit
    reg  [3:0] digit;
    always @(posedge clk) refresh <= refresh + 18'd1;

    always @(*) begin
        case (refresh[17:16])
            2'd0: begin an = 4'b1110; digit = d0; end
            2'd1: begin an = 4'b1101; digit = d1; end
            2'd2: begin an = 4'b1011; digit = d2; end
            default: begin an = 4'b0111; digit = d3; end
        endcase
        case (digit)                    //  gfedcba (1 = segment on), inverted below
            4'h0: seg = ~7'b0111111;
            4'h1: seg = ~7'b0000110;
            4'h2: seg = ~7'b1011011;
            4'h3: seg = ~7'b1001111;
            4'h4: seg = ~7'b1100110;
            4'h5: seg = ~7'b1101101;
            4'h6: seg = ~7'b1111101;
            4'h7: seg = ~7'b0000111;
            4'h8: seg = ~7'b1111111;
            4'h9: seg = ~7'b1101111;
            4'hA: seg = ~7'b1110111;
            4'hB: seg = ~7'b1111100;
            4'hC: seg = ~7'b0111001;
            4'hD: seg = ~7'b1011110;
            4'hE: seg = ~7'b1111001;
            default: seg = ~7'b1110001;  // F
        endcase
    end
endmodule
