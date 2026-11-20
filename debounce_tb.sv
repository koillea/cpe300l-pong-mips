`timescale 1ns/1ps
module debounce_tb;
  logic clk, reset, key_n, btn;
  int errors;

  debounce #(.N(8)) dut(clk, reset, key_n, btn);

  always #10 clk = ~clk;

  task bounce(input int n);
    repeat (n) begin
      key_n = ~key_n;
      #30;
    end
  endtask

  task check(input logic exp, input string msg);
    if (btn !== exp) begin
      $display("FAIL %s: btn=%0b expected %0b at %0t", msg, btn, exp, $time);
      errors++;
    end else
      $display("PASS %s: btn=%0b at %0t", msg, btn, $time);
  endtask

  initial begin
    $dumpfile("debounce_tb.vcd");
    $dumpvars(0, debounce_tb);
    clk = 0; reset = 1; key_n = 1; errors = 0;
    #45 reset = 0;
    #100 check(0, "idle");
    bounce(5);
    key_n = 0;
    #100 check(0, "during settle");
    #200 check(1, "press");
    key_n = 1; #60 key_n = 0;
    #100 check(1, "glitch ignored");
    bounce(5);
    key_n = 1;
    #400 check(0, "release");
    if (errors == 0) $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
