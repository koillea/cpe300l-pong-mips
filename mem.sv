//MEMORIES

//instruction memory, loaded from memfile.dat
module imem(input  logic [7:0]  a,
            output logic [31:0] rd);

  logic [31:0] RAM[255:0];

  initial
    $readmemh("memfile.dat", RAM);

  assign rd = RAM[a]; //word aligned

endmodule

//data memory, 64 words
module dmem(input  logic        clk, we,
            input  logic [31:0] a, wd,
            output logic [31:0] rd);

  logic [31:0] RAM[63:0];

  assign rd = RAM[a[7:2]];

  always_ff @(posedge clk)
    if (we) RAM[a[7:2]] <= wd;

endmodule
