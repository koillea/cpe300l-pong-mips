// DE2-115 wrapper
//SW[0] reset, KEY[3]/KEY[2] p1 up/down, KEY[1]/KEY[0] p2 up/down
//HEX7 p1 score, HEX0 p2 score

module pong_top(input  logic       CLOCK_50,
                input  logic [0:0] SW,
                input  logic [3:0] KEY,
                output logic       VGA_CLK,
                output logic       VGA_HS,
                output logic       VGA_VS,
                output logic       VGA_SYNC_N,
                output logic       VGA_BLANK_N,
                output logic [7:0] VGA_R,
                output logic [7:0] VGA_G,
                output logic [7:0] VGA_B,
                output logic [6:0] HEX0,
                output logic [6:0] HEX1,
                output logic [6:0] HEX2,
                output logic [6:0] HEX3,
                output logic [6:0] HEX4,
                output logic [6:0] HEX5,
                output logic [6:0] HEX6,
                output logic [6:0] HEX7,
                output logic [3:0] LEDR,
                output logic [0:0] LEDG);

  logic       vgaclk, reset;
  logic [3:0] btns;
  logic [3:0] score1, score2;

  assign reset = SW[0];

  //50MHz -> 25MHz, whole design runs off this
  always_ff @(posedge CLOCK_50, posedge reset)
    if (reset) vgaclk <= 1'b0;
    else       vgaclk <= ~vgaclk;

  assign VGA_CLK = vgaclk;

  //debouncers, keys are active low
  debounce db_p1up(.clk(vgaclk), .reset(reset), .pb_1(~KEY[3]), .pb_out(btns[3]));
  debounce db_p1dn(.clk(vgaclk), .reset(reset), .pb_1(~KEY[2]), .pb_out(btns[2]));
  debounce db_p2up(.clk(vgaclk), .reset(reset), .pb_1(~KEY[1]), .pb_out(btns[1]));
  debounce db_p2dn(.clk(vgaclk), .reset(reset), .pb_1(~KEY[0]), .pb_out(btns[0]));

  //system
  pong_system sys(
      .clk(vgaclk), .reset(reset),
      .btns(btns),
      .hsync(VGA_HS), .vsync(VGA_VS),
      .sync_b(VGA_SYNC_N), .blank_b(VGA_BLANK_N),
      .r(VGA_R), .g(VGA_G), .b(VGA_B),
      .score1(score1), .score2(score2),
      .int_en(LEDG[0])
  );

  //scores
  sevenseg s1(score1, HEX7);
  sevenseg s2(score2, HEX0);

  //unused displays off
  assign HEX1 = 7'h7F;
  assign HEX2 = 7'h7F;
  assign HEX3 = 7'h7F;
  assign HEX4 = 7'h7F;
  assign HEX5 = 7'h7F;
  assign HEX6 = 7'h7F;

  //leds show which buttons are held
  assign LEDR = btns;

endmodule

//SYSTEM
//cpu + memories + io + vga, split out so the testbench can use it
module pong_system(input  logic       clk, reset,
                   input  logic [3:0] btns,
                   output logic       hsync, vsync, sync_b, blank_b,
                   output logic [7:0] r, g, b,
                   output logic [3:0] score1, score2,
                   output logic       int_en);

  logic [31:0] pc, instr, readdata, dataadr, writedata;
  logic [31:0] dmem_rd, io_rd;
  logic        memwrite, is_io, frame;
  logic [9:0]  x, y;
  logic [9:0]  p1_y, p2_y, ball_x, ball_y;

  //cpu
  mips mips(clk, reset, pc, instr, memwrite, dataadr, writedata,
            readdata, frame, int_en);

  imem imem(pc[9:2], instr);

  //address decode, 0x100 and up is io
  assign is_io = dataadr[8];

  dmem dmem(clk, memwrite & ~is_io, dataadr, writedata, dmem_rd);

  mmio io(clk, reset, memwrite & is_io, dataadr, writedata, btns, io_rd,
          p1_y, p2_y, ball_x, ball_y, score1, score2);

  assign readdata = is_io ? io_rd : dmem_rd;

  //controller
  vgaController vgaCont(.vgaclk(clk), .reset(reset), .hsync(hsync), .vsync(vsync),
                        .sync_b(sync_b), .blank_b(blank_b), .frame(frame),
                        .hcnt(x), .vcnt(y));

  //renders pixels
  videoGen vGen(x, y, p1_y, p2_y, ball_x, ball_y, r, g, b);

endmodule
