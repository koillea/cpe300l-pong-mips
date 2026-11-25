module testbench_pong();
    logic clk, reset;
    logic [3:0] btns;
    logic hsync, vsync, sync_b, blank_b;
    logic [7:0] r, g, b;
    logic [3:0] score1, score2;
    logic int_en;
    integer frames;

    // instantiate device under test
    pong_system dut(clk, reset, btns, hsync, vsync, sync_b, blank_b,
                    r, g, b, score1, score2, int_en);

    // shorter lines so the sim doesnt take forever, game doesnt care
    defparam dut.vgaCont.HMAX = 10'd40;
    defparam dut.vgaCont.VMAX = 10'd490;

    // generate clock
    always begin
        clk = 1; #20; clk = 0; #20;
    end

    // count frame interrupts
    always @(posedge clk)
        if (reset) frames = 0;
        else if (dut.frame) frames = frames + 1;

    // test stimulus
    initial begin
        // initialize inputs
        reset = 1; btns = 4'b0000;
        #100;

        // release reset, main should turn on interrupts
        reset = 0;
        #2000;
        $display("ie after init = %b (expect 1)", int_en);

        // let 2 frames go by, ball should move right
        wait(frames == 2); #4000;
        $display("ball x = %0d, y = %0d (expect 322, 240)", dut.ball_x, dut.ball_y);
        $display("idle counter = %0d (should be > 0, main resumes after eret)", dut.dmem.RAM[0]);

        // hold p1 up and p2 down for 5 frames
        btns = 4'b1001;
        wait(frames == 7); #4000;
        $display("p1 y = %0d (expect 188), p2 y = %0d (expect 228)", dut.p1_y, dut.p2_y);
        btns = 4'b0000;

        // let the ball go, nobody moves so somebody scores
        wait(frames == 200); #4000;
        $display("score1 = %0d, score2 = %0d (one should be 1)", score1, score2);
        $display("ball x = %0d", dut.ball_x);

        $finish;
    end

endmodule
