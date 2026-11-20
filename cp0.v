`timescale 1ns/1ps

module cp0 (input clk, reset,
            input  mtc0, eret,
            input  [4:0]  addr,
            input  [31:0] wdata,
            input  [31:0] pc,
            input  [5:0]  hw_irq,
            output reg [31:0] rdata,
            output [31:0] epc_out,
            output intr);

  reg [31:0] status, epc;
  reg [5:0]  cause_ip;

  wire [5:0] pending = cause_ip & status[15:10];
  assign intr    = status[0] & ~status[1] & (|pending);
  assign epc_out = epc;

  always @(*)
    case (addr)
      5'd12:   rdata = status;
      5'd13:   rdata = {16'b0, cause_ip, 10'b0};
      5'd14:   rdata = epc;
      default: rdata = 32'b0;
    endcase

  always @(posedge clk, posedge reset)
    if (reset) begin
      status   <= 0;
      epc      <= 0;
      cause_ip <= 0;
    end else begin
      if (mtc0 && addr == 5'd13 && !intr)
        cause_ip <= wdata[15:10] | hw_irq;
      else
        cause_ip <= cause_ip | hw_irq;

      if (intr) begin
        epc       <= pc;
        status[1] <= 1'b1;
      end else begin
        if (eret) status[1] <= 1'b0;
        if (mtc0 && addr == 5'd12) status <= wdata;
        if (mtc0 && addr == 5'd14) epc    <= wdata;
      end
    end
endmodule
