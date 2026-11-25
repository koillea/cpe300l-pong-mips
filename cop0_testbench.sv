module testbench_cop0();
    logic clk, reset, irq, we, eret;
    logic [4:0] addr;
    logic [31:0] wd, pc, rd, epc;
    logic take_irq, ie;

    // instantiate device under test
    cop0 dut(clk, reset, irq, we, eret, addr, wd, pc, rd, epc, take_irq, ie);

    // generate clock
    always begin
        clk = 1; #5; clk = 0; #5;
    end

    // test stimulus
    initial begin
        // initialize inputs
        reset = 1; irq = 0; we = 0; eret = 0; addr = 5'd12; wd = 0; pc = 32'h40;
        #27;
        reset = 0;

        // irq with ie off, should not be taken
        irq = 1; #10; irq = 0;
        $display("Test 1 (ie off): take_irq = %b (expect 0)", take_irq);

        // mtc0 ie on, pending one should go now
        we = 1; wd = 1; #10; we = 0;
        $display("Test 2 (ie on, pending): take_irq = %b (expect 1)", take_irq);
        #10;
        $display("Test 3 (in handler): ie = %b (expect 0), epc = %h (expect 40)", ie, epc);

        // irq while in handler waits
        pc = 32'h184; irq = 1; #10; irq = 0;
        $display("Test 4 (nested): take_irq = %b (expect 0)", take_irq);

        // eret turns ie back on, then the waiting one gets taken
        eret = 1; #10; eret = 0; #1;
        $display("Test 5 (after eret): ie = %b, take_irq = %b (expect 1 1)", ie, take_irq);

        $finish;
    end

endmodule
