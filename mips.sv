//MIPS SINGLE CYCLE
//based on the harris & harris single cycle, added cop0 + interrupts

module mips(input  logic        clk, reset,
            output logic [31:0] pc,
            input  logic [31:0] instr,
            output logic        memwrite,
            output logic [31:0] aluout, writedata,
            input  logic [31:0] readdata,
            input  logic        irq,        //frame interrupt
            output logic        int_en);    //status ie bit

  logic       memtoreg, alusrc, regdst, regwrite, jump, zero;
  logic       branch, bne, jr, jal, mfc0, mtc0, eret;
  logic [1:0] immsrc;
  logic [2:0] alucontrol;
  logic       memwrite_raw, take_irq;

  controller c(instr[31:26], instr[25:21], instr[5:0],
               memtoreg, memwrite_raw, alusrc, regdst, regwrite, jump,
               branch, bne, jr, jal, mfc0, mtc0, eret, immsrc, alucontrol);

  datapath dp(clk, reset, memtoreg, alusrc, regdst, regwrite, jump,
              branch, bne, jr, jal, mfc0, mtc0, eret, immsrc, alucontrol,
              irq, zero, pc, instr, aluout, writedata, readdata,
              take_irq, int_en);

  //dont let the skipped instruction store anything
  assign memwrite = memwrite_raw & ~take_irq;

endmodule

//CONTROLLER
module controller(input  logic [5:0] op,
                  input  logic [4:0] rs,
                  input  logic [5:0] funct,
                  output logic       memtoreg, memwrite,
                  output logic       alusrc, regdst, regwrite, jump,
                  output logic       branch, bne, jr, jal,
                  output logic       mfc0, mtc0, eret,
                  output logic [1:0] immsrc,
                  output logic [2:0] alucontrol);

  logic [1:0] aluop;

  maindec md(op, rs, funct, memtoreg, memwrite, alusrc, regdst, regwrite,
             jump, branch, bne, jr, jal, mfc0, mtc0, eret, immsrc, aluop);
  aludec  ad(op, funct, aluop, alucontrol);

endmodule

//MAIN DECODER
module maindec(input  logic [5:0] op,
               input  logic [4:0] rs,
               input  logic [5:0] funct,
               output logic       memtoreg, memwrite,
               output logic       alusrc, regdst, regwrite, jump,
               output logic       branch, bne, jr, jal,
               output logic       mfc0, mtc0, eret,
               output logic [1:0] immsrc,
               output logic [1:0] aluop);

  always_comb begin
    //defaults so nothing latches
    regwrite = 0; regdst = 0; alusrc = 0; branch = 0;
    memwrite = 0; memtoreg = 0; jump = 0; aluop = 2'b00;
    bne = 0; jr = 0; jal = 0; mfc0 = 0; mtc0 = 0; eret = 0;
    immsrc = 2'b00;

    case(op)
      6'b000000: begin //rtype
                   if (funct == 6'b001000) jr = 1;  //jr
                   else begin regwrite = 1; regdst = 1; aluop = 2'b10; end
                 end
      6'b100011: begin regwrite = 1; alusrc = 1; memtoreg = 1; end //lw
      6'b101011: begin alusrc = 1; memwrite = 1; end                //sw
      6'b000100: begin branch = 1; aluop = 2'b01; end               //beq
      6'b000101: begin bne = 1; aluop = 2'b01; end                  //bne
      6'b001000: begin regwrite = 1; alusrc = 1; end                //addi
      6'b001100: begin regwrite = 1; alusrc = 1; immsrc = 2'b01; aluop = 2'b11; end //andi
      6'b001101: begin regwrite = 1; alusrc = 1; immsrc = 2'b01; aluop = 2'b11; end //ori
      6'b001010: begin regwrite = 1; alusrc = 1; aluop = 2'b11; end //slti
      6'b001111: begin regwrite = 1; alusrc = 1; immsrc = 2'b10; aluop = 2'b11; end //lui
      6'b000010: jump = 1;                                          //j
      6'b000011: begin jump = 1; jal = 1; regwrite = 1; end         //jal
      6'b010000: begin //cop0
                   if (rs == 5'b00000) begin mfc0 = 1; regwrite = 1; end //mfc0
                   else if (rs == 5'b00100) mtc0 = 1;                    //mtc0
                   else if (rs == 5'b10000 && funct == 6'b011000) eret = 1; //eret
                 end
      default: ; //unknown op does nothing
    endcase
  end

endmodule

//ALU DECODER
module aludec(input  logic [5:0] op,
              input  logic [5:0] funct,
              input  logic [1:0] aluop,
              output logic [2:0] alucontrol);

  always_comb
    case(aluop)
      2'b00: alucontrol = 3'b010;  //add for lw/sw/addi
      2'b01: alucontrol = 3'b110;  //sub for branches
      2'b11: case(op)              //itype logic ops
          6'b001100: alucontrol = 3'b000; //andi
          6'b001010: alucontrol = 3'b111; //slti
          default:   alucontrol = 3'b001; //ori and lui
        endcase
      default: case(funct)
          6'b100000: alucontrol = 3'b010; //add
          6'b100010: alucontrol = 3'b110; //sub
          6'b100100: alucontrol = 3'b000; //and
          6'b100101: alucontrol = 3'b001; //or
          6'b101010: alucontrol = 3'b111; //slt
          default:   alucontrol = 3'b010;
        endcase
    endcase

endmodule

//DATAPATH
module datapath(input  logic        clk, reset,
                input  logic        memtoreg, alusrc, regdst,
                input  logic        regwrite, jump,
                input  logic        branch, bne, jr, jal,
                input  logic        mfc0, mtc0, eret,
                input  logic [1:0]  immsrc,
                input  logic [2:0]  alucontrol,
                input  logic        irq,
                output logic        zero,
                output logic [31:0] pc,
                input  logic [31:0] instr,
                output logic [31:0] aluout, writedata,
                input  logic [31:0] readdata,
                output logic        take_irq,
                output logic        int_en);

  logic [4:0]  writereg;
  logic [31:0] pcnext, pcplus4, pcbranch, pcjump;
  logic [31:0] signimm, signimmsh, immext;
  logic [31:0] srca, srcb, result;
  logic [31:0] epc, cop0_rd;
  logic        pcsrc;

  //handler address
  parameter VECTOR = 32'h00000180;

  //next pc logic
  assign pcplus4  = pc + 32'd4;
  assign signimm  = {{16{instr[15]}}, instr[15:0]};
  assign signimmsh = {signimm[29:0], 2'b00};
  assign pcbranch = pcplus4 + signimmsh;
  assign pcjump   = {pcplus4[31:28], instr[25:0], 2'b00};
  assign pcsrc    = (branch & zero) | (bne & ~zero);

  always_comb begin
    if (take_irq)   pcnext = VECTOR;   //go to handler
    else if (eret)  pcnext = epc;      //back to where we left off
    else if (jr)    pcnext = srca;
    else if (jump)  pcnext = pcjump;
    else if (pcsrc) pcnext = pcbranch;
    else            pcnext = pcplus4;
  end

  always_ff @(posedge clk, posedge reset)
    if (reset) pc <= 32'd0;
    else       pc <= pcnext;

  //register file
  regfile rf(clk, regwrite & ~take_irq, instr[25:21], instr[20:16],
             writereg, result, srca, writedata);

  assign writereg = jal ? 5'd31 : (regdst ? instr[15:11] : instr[20:16]);

  always_comb begin
    if (jal)           result = pcplus4;
    else if (mfc0)     result = cop0_rd;
    else if (memtoreg) result = readdata;
    else               result = aluout;
  end

  //immediate: sign, zero, or upper for lui
  assign immext = (immsrc == 2'b01) ? {16'b0, instr[15:0]} :
                  (immsrc == 2'b10) ? {instr[15:0], 16'b0} : signimm;

  assign srcb = alusrc ? immext : writedata;
  alu alu(srca, srcb, alucontrol, aluout, zero);

  //coprocessor 0
  cop0 cp0(clk, reset, irq, mtc0 & ~take_irq, eret, instr[15:11],
           writedata, pc, cop0_rd, epc, take_irq, int_en);

endmodule

//COP0
//reg 12 status (bit 0 = ie), reg 13 cause, reg 14 epc
module cop0(input  logic        clk, reset,
            input  logic        irq,
            input  logic        we,
            input  logic        eret,
            input  logic [4:0]  addr,
            input  logic [31:0] wd,
            input  logic [31:0] pc,
            output logic [31:0] rd,
            output logic [31:0] epc,
            output logic        take_irq,
            output logic        ie);

  logic pending;  //irq waiting to be serviced
  logic cause_ip; //cause bit for software to look at

  //only take it when ie is on and we arent already doing eret
  assign take_irq = pending & ie & ~eret;

  always_ff @(posedge clk, posedge reset) begin
    if (reset) begin
      pending  <= 0;
      ie       <= 0;
      epc      <= 32'd0;
      cause_ip <= 0;
    end
    else begin
      if (take_irq) begin
        epc      <= pc;   //save return address
        ie       <= 0;    //no nested interrupts
        pending  <= irq;  //new one sneaks in, keep it
        cause_ip <= 1;
      end
      else begin
        if (irq) pending <= 1;
        if (eret) begin
          ie       <= 1;
          cause_ip <= 0;
        end
        else if (we && addr == 5'd12) ie <= wd[0];
        else if (we && addr == 5'd14) epc <= wd;
      end
    end
  end

  always_comb
    case(addr)
      5'd12:   rd = {31'b0, ie};
      5'd13:   rd = {21'b0, cause_ip, 10'b0}; //ip bit 10 like real mips
      5'd14:   rd = epc;
      default: rd = 32'd0;
    endcase

endmodule

//REGFILE
module regfile(input  logic        clk,
               input  logic        we3,
               input  logic [4:0]  ra1, ra2, wa3,
               input  logic [31:0] wd3,
               output logic [31:0] rd1, rd2);

  logic [31:0] rf[31:0];

  //write on rising edge, read is combinational
  always_ff @(posedge clk)
    if (we3) rf[wa3] <= wd3;

  //reg 0 is always 0
  assign rd1 = (ra1 != 0) ? rf[ra1] : 32'd0;
  assign rd2 = (ra2 != 0) ? rf[ra2] : 32'd0;

endmodule

//ALU
module alu(input  logic [31:0] a, b,
           input  logic [2:0]  f,
           output logic [31:0] y,
           output logic        zero);

  logic [31:0] bb, sum;
  logic [1:0]  op;
  logic        slt;

  assign bb  = f[2] ? ~b : b;
  assign sum = a + bb + f[2];
  assign op  = f[1:0];
  assign slt = (a[31] != b[31]) ? a[31] : sum[31]; //works with overflow too

  always_comb
    case(op)
      2'b00: y = a & bb;
      2'b01: y = a | bb;
      2'b10: y = sum;
      default: y = slt ? 32'd1 : 32'd0; //slt
    endcase

  assign zero = (y == 32'd0);

endmodule
