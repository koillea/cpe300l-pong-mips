//CONTROLLER
//640x480 @ 60hz, needs a 25MHz vgaclk
module vgaController #(parameter HMAX = 10'd800, VMAX = 10'd525)
     (input  logic vgaclk, reset,
      output logic hsync, vsync, sync_b, blank_b,
      output logic frame,          //1 clk pulse when drawing area ends
      output logic [9:0] hcnt, vcnt);

  always_ff @(posedge vgaclk, posedge reset) begin
    if (reset) begin
      hcnt <= 0; vcnt <= 0; //clear on reset
    end
    else if (hcnt == HMAX - 1) begin
      hcnt <= 0;            //next line
      if (vcnt == VMAX - 1) vcnt <= 0; //back to the top
      else                  vcnt <= vcnt + 10'd1;
    end
    else hcnt <= hcnt + 10'd1;
  end

  //active low for timing
  assign hsync   = ~((hcnt >= 656) & (hcnt < 752)); //hsync pulse
  assign vsync   = ~((vcnt >= 490) & (vcnt < 492)); //vsync pulse
  assign sync_b  = 1'b0;                            //set to 0
  assign blank_b = (hcnt < 640) & (vcnt < 480);     //draw in this area only

  //start of vertical blank, this is the interrupt
  assign frame = (hcnt == 0) & (vcnt == 480);

endmodule

//VIDEOGEN
module videoGen(input  logic [9:0] x, y,
                input  logic [9:0] p1_y, p2_y,
                input  logic [9:0] ball_x, ball_y,
                output logic [7:0] r, g, b);

  logic in_p1, in_p2, in_ball, in_net; //for drawing

  //left paddle at x=16, right paddle at x=616, both 8x64
  assign in_p1 = (x >= 16 && x < 24) && (y >= p1_y && y < p1_y + 64);
  assign in_p2 = (x >= 616 && x < 624) && (y >= p2_y && y < p2_y + 64);

  //ball is 8x8
  assign in_ball = (x >= ball_x && x < ball_x + 8) && (y >= ball_y && y < ball_y + 8);

  //dashed net down the middle
  assign in_net = (x >= 318 && x < 322) && (y[4] == 1'b0);

  always_comb begin
    if (in_ball)            begin r = 8'hFF; g = 8'hFF; b = 8'h00; end //yellow ball
    else if (in_p1 | in_p2) begin r = 8'hFF; g = 8'hFF; b = 8'hFF; end //white paddles
    else if (in_net)        begin r = 8'h60; g = 8'h60; b = 8'h60; end //grey net
    else                    begin r = 8'h00; g = 8'h00; b = 8'h00; end
  end

endmodule
