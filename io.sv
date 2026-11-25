//MEMORY MAPPED IO
//0x100 paddle 1 y   0x104 paddle 2 y
//0x108 ball x       0x10C ball y
//0x110 score 1      0x114 score 2
//0x118 buttons (read only) {p1up, p1dn, p2up, p2dn}

module mmio(input  logic        clk, reset,
            input  logic        we,
            input  logic [31:0] a, wd,
            input  logic [3:0]  btns,
            output logic [31:0] rd,
            output logic [9:0]  p1_y, p2_y, ball_x, ball_y,
            output logic [3:0]  score1, score2);

  logic [2:0] sel; //which register
  assign sel = a[4:2];

  always_ff @(posedge clk, posedge reset) begin
    if (reset) begin
      p1_y   <= 10'd208; //middle of screen
      p2_y   <= 10'd208;
      ball_x <= 10'd316;
      ball_y <= 10'd236;
      score1 <= 4'd0;
      score2 <= 4'd0;
    end
    else if (we) begin
      case(sel)
        3'd0: p1_y   <= wd[9:0];
        3'd1: p2_y   <= wd[9:0];
        3'd2: ball_x <= wd[9:0];
        3'd3: ball_y <= wd[9:0];
        3'd4: score1 <= wd[3:0];
        3'd5: score2 <= wd[3:0];
        default: ;
      endcase
    end
  end

  //readback
  always_comb
    case(sel)
      3'd0:    rd = {22'b0, p1_y};
      3'd1:    rd = {22'b0, p2_y};
      3'd2:    rd = {22'b0, ball_x};
      3'd3:    rd = {22'b0, ball_y};
      3'd4:    rd = {28'b0, score1};
      3'd5:    rd = {28'b0, score2};
      3'd6:    rd = {28'b0, btns};
      default: rd = 32'd0;
    endcase

endmodule

//DEBOUNCE
//output is the clean level, button has to hold still for DEBOUNCE_MAX clocks
module debounce #(parameter DEBOUNCE_MAX = 20'd250000) //10ms at 25MHz
  (input  logic clk,
   input  logic reset,
   input  logic pb_1,
   output logic pb_out);

  logic [19:0] counter;
  logic sync0, sync1; //2 flop sync, buttons are async
  logic prev;

  always_ff @(posedge clk, posedge reset) begin
    if (reset) begin
      sync0 <= 0; sync1 <= 0;
    end
    else begin
      sync0 <= pb_1; sync1 <= sync0;
    end
  end

  always_ff @(posedge clk, posedge reset) begin
    if (reset) begin
      counter <= 20'd0;
      prev    <= 1'b0;
      pb_out  <= 1'b0;
    end
    else if (sync1 != prev) begin
      counter <= 20'd0;   //still bouncing
      prev    <= sync1;
    end
    else if (counter < DEBOUNCE_MAX) begin
      counter <= counter + 20'd1;
    end
    else begin
      pb_out <= prev;     //held long enough
    end
  end

endmodule

//SEVEN SEG
//active low for the de2-115
module sevenseg(input  logic [3:0] d,
                output logic [6:0] seg);

  always_comb
    case(d)
      4'd0: seg = 7'b1000000;
      4'd1: seg = 7'b1111001;
      4'd2: seg = 7'b0100100;
      4'd3: seg = 7'b0110000;
      4'd4: seg = 7'b0011001;
      4'd5: seg = 7'b0010010;
      4'd6: seg = 7'b0000010;
      4'd7: seg = 7'b1111000;
      4'd8: seg = 7'b0000000;
      4'd9: seg = 7'b0010000;
      default: seg = 7'b1111111; //blank
    endcase

endmodule
