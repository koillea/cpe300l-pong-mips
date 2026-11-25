`timescale 1ns/1ps
module cp0_tb;
  logic        clk, reset, mtc0, eret, intr;
  logic [4:0]  addr;
  logic [31:0] wdata, pc, rdata, epc_out;
  logic [5:0]  hw_irq;
  int errors;

  cp0 dut(clk, reset, mtc0, eret, addr, wdata, pc, hw_irq, rdata, epc_out, intr);

  always #5 clk = ~clk;

  task check(input logic [31:0] got, exp, input string msg);
    if (got !== exp) begin
      $display("FAIL %s: got %h expected %h at %0t", msg, got, exp, $time);
      errors++;
    end else
      $display("PASS %s: %h", msg, got);
  endtask

  task write_cp0(input logic [4:0] a, input logic [31:0] d);
    @(negedge clk);
    mtc0 = 1; addr = a; wdata = d;
    @(negedge clk);
    mtc0 = 0; wdata = 0;
  endtask

  task read_cp0(input logic [4:0] a, input logic [31:0] exp, input string msg);
    @(negedge clk);
    addr = a;
    #1 check(rdata, exp, msg);
  endtask

  task pulse_irq(input logic [5:0] irq);
    @(negedge clk);
    hw_irq = irq;
    @(negedge clk);
    hw_irq = 0;
  endtask

  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, cp0_tb);
    clk = 0; reset = 1; mtc0 = 0; eret = 0;
    addr = 0; wdata = 0; pc = 32'h00000040; hw_irq = 0; errors = 0;
    #12 reset = 0;

    read_cp0(12, 32'h0, "status after reset");
    read_cp0(13, 32'h0, "cause after reset");
    read_cp0(14, 32'h0, "epc after reset");
    check(intr, 0, "no interrupt after reset");

    write_cp0(12, 32'h00000401);
    read_cp0(12, 32'h00000401, "status written (IE=1, IM0=1)");
    check(intr, 0, "no interrupt without irq");

    pc = 32'h00000048;
    @(negedge clk);
    hw_irq = 6'b000001;
    @(posedge clk); #1;
    check(intr, 1, "interrupt raised on irq");
    @(negedge clk);
    hw_irq = 0;
    @(posedge clk); #1;
    check(intr, 0, "interrupt dropped after taken");
    check(epc_out, 32'h00000048, "epc saved pc");
    read_cp0(12, 32'h00000403, "status EXL set");
    read_cp0(13, 32'h00000400, "cause IP0 set");

    pc = 32'h00000080;
    write_cp0(13, 32'h0);
    read_cp0(13, 32'h0, "cause cleared by handler");

    @(negedge clk); eret = 1;
    @(negedge clk); eret = 0;
    read_cp0(12, 32'h00000401, "status EXL cleared by eret");
    check(epc_out, 32'h00000048, "epc returns to saved pc");
    check(intr, 0, "no interrupt after eret");

    write_cp0(12, 32'h00000001);
    pulse_irq(6'b000001);
    #1 check(intr, 0, "masked irq ignored (IM0=0)");
    read_cp0(13, 32'h00000400, "masked irq still pending in cause");
    write_cp0(13, 32'h0);

    write_cp0(12, 32'h00000400);
    pulse_irq(6'b000001);
    #1 check(intr, 0, "irq ignored when IE=0");
    write_cp0(13, 32'h0);

    write_cp0(14, 32'h00001234);
    read_cp0(14, 32'h00001234, "epc written by mtc0");
    read_cp0(0, 32'h0, "unused register reads 0");

    if (errors == 0) $display("ALL TESTS PASSED");
    else $display("%0d TESTS FAILED", errors);
    $finish;
  end
endmodule
