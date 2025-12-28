`timescale 1ns / 1ps


module riscv32(
    input clk,
    input rst
    );

    // --- Fetch stage wires ---
    wire [31:0] InstrD, PCD, PCPlus4D;
    wire PCSrcE;
    wire [31:0] PCTargetE;

    // --- Decode stage wires ---
    wire RegWriteE, ALUSrcE, MemWriteE, BranchE;
    wire [1:0] ResultSrcE;
    wire [3:0] ALUControlE;
    wire [31:0] RD1_E, RD2_E, Imm_Ext_E;
    wire [4:0] RS1_E, RS2_E, RD_E;
    wire [31:0] PCE, PCPlus4E;
    wire MemReadE;

    // --- Execute stage wires ---
    wire RegWriteM, MemWriteM;
    wire [1:0] ResultSrcM;
    wire [4:0] RD_M;
    wire [31:0] PCPlus4M, WriteDataM, ALU_ResultM;

    // --- Memory stage wires ---
    wire RegWriteW;
    wire [1:0] ResultSrcW;
    wire [4:0] RD_W;
    wire [31:0] PCPlus4W, ALU_ResultW, ReadDataW;

    // --- Hazard forwarding wires ---
    wire [1:0] ForwardAE, ForwardBE;
    wire StallF, StallD, FlushE;

    // --- Writeback result ---
    wire [31:0] ResultW;

    // --- Fetch stage ---
    fetch_cycle FETCH (
        .clk(clk),
        .rst(rst),
        .PCSrcE(PCSrcE),
        .PCTargetE(PCTargetE),
        .InstrD(InstrD),
        .PCD(PCD),
        .PCPlus4D(PCPlus4D),
        .StallF(StallF), // <-- ADD THIS
        .StallD(StallD)
    );

    // --- Decode stage ---
    decode_cycle DECODE (
        .clk(clk),
        .rst(rst),
        .RegWriteW(RegWriteW),
        .RDW(RD_W),
        .InstrD(InstrD),
        .PCD(PCD),
        .StallD(StallD), // <-- ADD THIS
         .FlushE(FlushE),
        .PCPlus4D(PCPlus4D),
        .ResultW(ResultW),
        .RegWriteE(RegWriteE),
        .ALUSrcE(ALUSrcE),
        .MemWriteE(MemWriteE),
        .ResultSrcE(ResultSrcE),
        .BranchE(BranchE),
        .ALUControlE(ALUControlE),
        .RD1_E(RD1_E),
        .RD2_E(RD2_E),
        .Imm_Ext_E(Imm_Ext_E),
        .RS1_E(RS1_E),
        .RS2_E(RS2_E),
        .RD_E(RD_E),
        .PCE(PCE),
        .PCPlus4E(PCPlus4E),
        .MemReadE(MemReadE)
    );

    // --- Execute stage ---
    execute_cycle EXECUTE (
        .clk(clk),
        .rst(rst),
        .RegWriteE(RegWriteE),
        .ALUSrcE(ALUSrcE),
        .MemWriteE(MemWriteE),
        .ResultSrcE(ResultSrcE),
        .BranchE(BranchE),
        .ALUControlE(ALUControlE),
        .RD1_E(RD1_E),
        .RD2_E(RD2_E),
        .Imm_Ext_E(Imm_Ext_E),
        .RD_E(RD_E),
        .PCE(PCE),
        .PCPlus4E(PCPlus4E),
        .ResultW(ResultW),
        .ForwardA_E(ForwardAE),
        .ForwardB_E(ForwardBE),
        .PCSrcE(PCSrcE),
        .RegWriteM(RegWriteM),
        .MemWriteM(MemWriteM),
        .ResultSrcM(ResultSrcM),
        .RD_M(RD_M),
        .PCPlus4M(PCPlus4M),
        .WriteDataM(WriteDataM),
        .ALU_ResultM(ALU_ResultM),
        .PCTargetE(PCTargetE)
    );

    // --- Memory stage ---
    memory_cycle MEMORY (
        .clk(clk),
        .rst(rst),
        .RegWriteM(RegWriteM),
        .MemWriteM(MemWriteM),
        .ResultSrcM(ResultSrcM),
        .RD_M(RD_M),
        .PCPlus4M(PCPlus4M),
        .WriteDataM(WriteDataM),
        .ALU_ResultM(ALU_ResultM),
        .RegWriteW(RegWriteW),
        .ResultSrcW(ResultSrcW),
        .RD_W(RD_W),
        .PCPlus4W(PCPlus4W),
        .ALU_ResultW(ALU_ResultW),
        .ReadDataW(ReadDataW)
    );

    // --- Writeback stage ---
    writeback_cycle WB (
        .clk(clk),
        .rst(rst),
        .ResultSrcW(ResultSrcW),
        .PCPlus4W(PCPlus4W),
        .ALU_ResultW(ALU_ResultW),
        .ReadDataW(ReadDataW),
        .ResultW(ResultW)
    );

    // --- Hazard unit ---
    hazard_unit HAZARD (
        .rst(rst),
        .RegWriteM(RegWriteM),
        .RegWriteW(RegWriteW),
        .MemReadE(MemReadE), 
        .RD_M(RD_M),
        .RD_W(RD_W),
        .RD_E(RD_E),
        .Rs1_E(RS1_E),
        .Rs2_E(RS2_E),
        .Rs1_D(InstrD[19:15]),
        .Rs2_D(InstrD[24:20]),
        .StallF(StallF),
        .StallD(StallD),
        .FlushE(FlushE),
        .ForwardAE(ForwardAE),
        .ForwardBE(ForwardBE)
    );

endmodule


module alu(
    input [31:0] A,
    input [31:0] B,
    input [3:0] ALUctrl,
    output reg [31:0] result,
    output zero
);
always @(*) begin
    case (ALUctrl)
        4'b0000: result = A + B;
        4'b0001: result = A - B;
        4'b0010: result = A & B;
        4'b0011: result = A | B;
        4'b0100: result = A ^ B;
        4'b0101: result = ($signed(A) < $signed(B)) ? 32'b1 : 32'b0;
        4'b0110: result = (A < B) ? 32'b1 : 32'b0;
        4'b0111: result = A << B[4:0];
        4'b1000: result = A >> B[4:0];
        4'b1001: result = $signed(A) >>> B[4:0];
        default: result = 32'b0;
    endcase
end
assign zero = (result == 32'b0);
endmodule

module alu_decoder(
    input [2:0] funct3,
    input [6:0] funct7,
    input [1:0] ALUop,
    output reg [3:0] ALUctrl
);
always @(*) begin 
    case(ALUop)
        2'b00 : ALUctrl = 4'b0000;
        2'b01 : ALUctrl = 4'b0001;
        2'b10 : begin
            case(funct3)
                3'b000: ALUctrl = (funct7[5]) ? 4'b0001 : 4'b0000;
                3'b111: ALUctrl = 4'b0010;
                3'b110: ALUctrl = 4'b0011;
                3'b100: ALUctrl = 4'b0100;
                3'b010: ALUctrl = 4'b0101;
                3'b011: ALUctrl = 4'b0110;
                3'b001: ALUctrl = 4'b0111;
                3'b101: ALUctrl = (funct7[5]) ? 4'b1001 : 4'b1000;
                default: ALUctrl = 4'b0000;
            endcase
        end
        default: ALUctrl = 4'b0000;
    endcase
end
endmodule

module Control_Unit(
    input [6:0] Op,
    input [2:0] funct3,
    input [6:0] funct7,
    output [1:0] ImmSrc,
    output RegWrite,
    output ALUSrc,
    output MemWrite,
    output [1:0] ResultSrc,
    output Branch,
    output [3:0] ALUctrl,
    output MemRead

    );

wire [1:0] ALUOp;
wire [1:0] ResultSrc_w;

Main_Decoder uut(
    .Op(Op),
    .RegWrite(RegWrite),
    .ImmSrc(ImmSrc),
    .MemWrite(MemWrite),
    .ResultSrc(ResultSrc_w),
    .Branch(Branch),
    .ALUSrc(ALUSrc),
    .ALUOp(ALUOp),
    .MemRead(MemRead)
    );

assign ResultSrc = ResultSrc_w;

alu_decoder dut(
    .ALUop(ALUOp),
    .funct3(funct3),
    .funct7(funct7),
    .ALUctrl(ALUctrl)
    );
endmodule

module Data_Memory(
    input clk,
    input rst,
    input WE,
    input [31:0] A,
    input [31:0] WD,
    output [31:0] RD
    );

reg [31:0] mem [1023:0];

always @(posedge clk) begin
    if (WE)
        mem[A[11:2]] <= WD;
end

assign RD = (rst) ? 32'd0 : mem[A[11:2]];

initial begin
    mem[0] = 32'h00000000;
end
endmodule

module hazard_unit(
    input rst,
    input RegWriteM, RegWriteW,
    input MemReadE,
    input [4:0] RD_M, RD_W, RD_E,
    input [4:0] Rs1_E, Rs2_E,
    input [4:0] Rs1_D, Rs2_D,
    output reg StallF,
    output reg StallD,
    output reg FlushE,
    output [1:0] ForwardAE,
    output [1:0] ForwardBE
    );

assign ForwardAE = (rst == 1'b1) ? 2'b00 :
                       ((RegWriteM && (RD_M != 5'h00) && (RD_M == Rs1_E)) ? 2'b10 :
                       ((RegWriteW && (RD_W != 5'h00) && (RD_W == Rs1_E)) ? 2'b01 : 2'b00));
    
assign ForwardBE = (rst == 1'b1) ? 2'b00 :
                    ((RegWriteM && (RD_M != 5'h00) && (RD_M == Rs2_E)) ? 2'b10 :
                    ((RegWriteW && (RD_W != 5'h00) && (RD_W == Rs2_E)) ? 2'b01 : 2'b00));

always @(*) begin
    if (rst) begin
        StallF = 1'b0;
        StallD = 1'b0;
        FlushE = 1'b0;
    end
    else if (MemReadE && ((RD_E == Rs1_D) || (RD_E == Rs2_D))) begin
        StallF = 1'b1;
        StallD = 1'b1;
        FlushE = 1'b1;
    end
    else begin
        StallF = 1'b0;
        StallD = 1'b0;
        FlushE = 1'b0;
    end
end

endmodule

module Main_Decoder(
    input [6:0] Op,
    output [1:0] ALUOp,
    output RegWrite,
    output [1:0] ImmSrc,
    output MemWrite,
    output [1:0] ResultSrc,
    output Branch,
    output ALUSrc,
    output MemRead
    );

assign RegWrite = (Op == 7'b0000011 | Op == 7'b0110011 | Op == 7'b0010011) ? 1'b1 : 1'b0;
assign ImmSrc = (Op == 7'b0100011) ? 2'b01 :
                (Op == 7'b1100011) ? 2'b10 : 2'b00;
assign ALUSrc = (Op == 7'b0000011 | Op == 7'b0100011 | Op == 7'b0010011) ? 1'b1 : 1'b0;
assign MemWrite = (Op == 7'b0100011) ? 1'b1 : 1'b0;
assign ResultSrc = (Op == 7'b0000011) ? 2'b01 : 2'b00;
assign Branch = (Op == 7'b1100011) ? 1'b1 : 1'b0;
assign ALUOp = (Op == 7'b0110011) ? 2'b10 :
               (Op == 7'b1100011) ? 2'b01 : 2'b00;
assign MemRead   = (Op == 7'b0000011);
endmodule

module Mux (
    input [31:0] a,
    input [31:0] b,
    input s,
    output [31:0] c
    );
assign c = (s) ? b : a;
endmodule

module Mux_3_by_1(
    input [31:0] a,
    input [31:0] b,
    input [31:0] c,
    input [1:0] s,
    output [31:0] d
    );
assign d = (s == 2'b00) ? a : (s == 2'b01) ? b : (s == 2'b10) ? c : 32'h00000000;
endmodule

module PC(
    input clk,
    input rst,
    input en, // <-- ADD THIS
    input [31:0] PC_Next,
    output reg [31:0] PC
    );
always@(posedge clk or posedge rst) begin // <-- Use async reset
    if(rst)
        PC <= 32'b0;
    else if (en) // <-- ADD THIS
        PC <= PC_Next;
    // If 'en' is 0, the PC holds its value (stalls)
end
endmodule

module PC_Adder(a,b,c);

input [31:0]a,b;
output [31:0]c;

assign c = a + b;
endmodule

module Register_File(
    input clk,
    input rst,
    input WE3,
    input[4:0]A1,
    input[4:0]A2,
    input [4:0]A3,
    input [31:0]WD3,
    output [31:0]RD1,
    output [31:0]RD2
    );

reg [31:0] Register [31:0];
integer i;

always @(posedge clk) begin
    if (rst) begin
         for (i = 0; i < 32; i = i + 1)
            Register[i] <= 32'h0;
    end
    else if(WE3 && (A3 != 5'h00))
        Register[A3] <= WD3;
end


assign RD1 = (rst) ? 32'd0 : Register[A1];
assign RD2 = (rst) ? 32'd0 : Register[A2];

initial begin
    Register[0] = 32'h00000000;
end
endmodule

module Sign_Extend(
    input  [31:0] In,
    input  [1:0]  ImmSrc,
    output reg [31:0] Imm_Ext
    );

always @(*) begin
    case (ImmSrc)
        2'b00: Imm_Ext = {{20{In[31]}}, In[31:20]};
        2'b01: Imm_Ext = {{20{In[31]}}, In[31:25], In[11:7]};
        2'b10: Imm_Ext = {{19{In[31]}}, In[31], In[7], In[30:25], In[11:8], 1'b0};
        default: Imm_Ext = 32'h00000000;
    endcase
end
endmodule

module writeback_cycle(
    input clk,
    input rst,
    input [1:0] ResultSrcW,
    input [31:0] PCPlus4W,
    input [31:0] ALU_ResultW,
    input [31:0] ReadDataW,
    output [31:0] ResultW
    );

Mux_3_by_1 result_mux(
    .a(ALU_ResultW),
    .b(ReadDataW),
    .c(PCPlus4W),
    .s(ResultSrcW),
    .d(ResultW)
    );
endmodule

module memory_cycle(
    input clk, 
    input rst, 
    input RegWriteM, 
    input MemWriteM, 
    input [1:0] ResultSrcM,
    input [4:0] RD_M, 
    input [31:0] PCPlus4M, 
    input [31:0] WriteDataM, 
    input [31:0] ALU_ResultM,
    output RegWriteW, 
    output [1:0] ResultSrcW, 
    output [4:0] RD_W,
    output [31:0] PCPlus4W, 
    output [31:0] ALU_ResultW, 
    output [31:0] ReadDataW
    );

wire [31:0] ReadDataM;

reg RegWriteM_r;
reg [1:0] ResultSrcM_r;
reg [4:0] RD_M_r;
reg [31:0] PCPlus4M_r, ALU_ResultM_r, ReadDataM_r;

Data_Memory dmem( 
    .clk(clk),
    .rst(rst),
    .WE(MemWriteM),
    .WD(WriteDataM),
    .A(ALU_ResultM),
    .RD(ReadDataM)
    );

always @(posedge clk) begin
    if (rst) begin
        RegWriteM_r <= 1'b0; 
        ResultSrcM_r <= 2'b00;
        RD_M_r <= 5'h00;
        PCPlus4M_r <= 32'h00000000; 
        ALU_ResultM_r <= 32'h00000000; 
        ReadDataM_r <= 32'h00000000;
    end
    else begin
        RegWriteM_r <= RegWriteM; 
        ResultSrcM_r <= ResultSrcM;
        RD_M_r <= RD_M;
        PCPlus4M_r <= PCPlus4M; 
        ALU_ResultM_r <= ALU_ResultM; 
        ReadDataM_r <= ReadDataM;
    end
end 

assign RegWriteW = RegWriteM_r;
assign ResultSrcW = ResultSrcM_r;
assign RD_W = RD_M_r;
assign PCPlus4W = PCPlus4M_r;
assign ALU_ResultW = ALU_ResultM_r;
assign ReadDataW = ReadDataM_r;

endmodule

module Instruction_Memory(
    input rst,
    input [31:0]A,
    output [31:0]RD
    );
reg [31:0] mem [1023:0];

assign RD = mem[A[31:2]];

  initial begin
    $readmemh("memfile.hex",mem);
  end

endmodule

module decode_cycle(
    input clk,
    input rst,
    input RegWriteW,
    input [4:0] RDW,
    input [31:0] InstrD,
    input [31:0] PCD,
    input [31:0] PCPlus4D,
    input [31:0] ResultW,
    input StallD, // <-- ADD THIS
    input FlushE,
    output RegWriteE,
    output ALUSrcE,
    output MemWriteE,
    output [1:0] ResultSrcE,
    output BranchE,
    output [3:0] ALUControlE,
    output [31:0] RD1_E,
    output [31:0] RD2_E,
    output [31:0] Imm_Ext_E,
    output [4:0] RS1_E,
    output [4:0] RS2_E,
    output [4:0] RD_E,
    output [31:0] PCE,
    output [31:0] PCPlus4E,
    output MemReadE
    );

wire [1:0]RegWriteD;
wire  ALUSrcD, MemWriteD, BranchD, MemReadD;
wire [1:0] ResultSrcD;
wire [1:0] ImmSrcD;
wire [3:0] ALUControlD;
wire [31:0] RD1_D, RD2_D, Imm_Ext_D;

reg RegWriteD_r, ALUSrcD_r, MemWriteD_r,  BranchD_r;
reg [1:0] ResultSrcD_r;
reg [4:0] ALUControlD_r;
reg [31:0] RD1_D_r, RD2_D_r, Imm_Ext_D_r;
reg [4:0] RD_D_r, RS1_D_r, RS2_D_r;
reg [31:0] PCD_r, PCPlus4D_r;

Control_Unit dut(
    .Op(InstrD[6:0]),
    .RegWrite(RegWriteD),
    .ImmSrc(ImmSrcD),
    .ALUSrc(ALUSrcD),
    .MemWrite(MemWriteD),
    .ResultSrc(ResultSrcD),
    .Branch(BranchD),
    .funct3(InstrD[14:12]),
    .funct7(InstrD[31:25]),
    .ALUctrl(ALUControlD),
    .MemRead(MemReadD)

    );

Register_File uut(
    .clk(clk),
    .rst(rst),
    .WE3(RegWriteW),
    .WD3(ResultW),
    .A1(InstrD[19:15]),
    .A2(InstrD[24:20]),
    .A3(RDW),
    .RD1(RD1_D),
    .RD2(RD2_D)
    );

Sign_Extend syn(
    .In(InstrD[31:0]),
    .Imm_Ext(Imm_Ext_D),
    .ImmSrc(ImmSrcD)
    );

always @(posedge clk or posedge rst) begin
    if(rst) begin
        RegWriteD_r <= 1'b0;
        ALUSrcD_r <= 1'b0;
        MemWriteD_r <= 1'b0;
        ResultSrcD_r <= 2'b00;
        BranchD_r <= 1'b0;
        ALUControlD_r <= 4'b0000; 
        RD1_D_r <= 32'h00000000; 
        RD2_D_r <= 32'h00000000; 
        Imm_Ext_D_r <= 32'h00000000;
        RD_D_r <= 5'h00;
        PCD_r <= 32'h00000000; 
        PCPlus4D_r <= 32'h00000000;
        RS1_D_r <= 5'h00;
        RS2_D_r <= 5'h00;
        MemReadD_r   <= 1'b0;   

    end
else if (FlushE) begin 
            
            RegWriteD_r <= 1'b0;
            ALUSrcD_r <= 1'b0;
            MemWriteD_r <= 1'b0;
            ResultSrcD_r <= 2'b00;
            BranchD_r <= 1'b0;
            ALUControlD_r <= 4'b0000; 
            RD1_D_r <= 32'h00000000; 
            RD2_D_r <= 32'h00000000; 
            Imm_Ext_D_r <= 32'h00000000;
            RD_D_r <= 5'h00;
            PCD_r <= 32'h00000000; 
            PCPlus4D_r <= 32'h00000000;
            RS1_D_r <= 5'h00;
            RS2_D_r <= 5'h00;
            MemReadD_r <= 1'b0;
        end
        else if (!StallD) begin 
            
            RegWriteD_r <= RegWriteD;
            ALUSrcD_r <= ALUSrcD;
            MemWriteD_r <= MemWriteD;
            ResultSrcD_r <= ResultSrcD;
            BranchD_r <= BranchD;
            ALUControlD_r <= ALUControlD;
            RD1_D_r <= RD1_D; 
            RD2_D_r <= RD2_D; 
            Imm_Ext_D_r <= Imm_Ext_D;
            RD_D_r <= InstrD[11:7];
            PCD_r <= PCD; 
            PCPlus4D_r <= PCPlus4D;
            RS1_D_r <= InstrD[19:15];
            RS2_D_r <= InstrD[24:20];
            MemReadD_r <= MemReadD;
        end
end
assign RegWriteE = RegWriteD_r;
assign ALUSrcE = ALUSrcD_r;
assign MemWriteE = MemWriteD_r;
assign ResultSrcE = ResultSrcD_r;
assign BranchE = BranchD_r;
assign ALUControlE = ALUControlD_r;
assign RD1_E = RD1_D_r;
assign RD2_E = RD2_D_r;
assign Imm_Ext_E = Imm_Ext_D_r;
assign RD_E = RD_D_r;
assign PCE = PCD_r;
assign PCPlus4E = PCPlus4D_r;
assign RS1_E = RS1_D_r;
assign RS2_E = RS2_D_r;
assign MemReadE    = MemReadD_r; 

endmodule

module execute_cycle(
    input clk,
    input rst,
    input RegWriteE,
    input ALUSrcE,
    input MemWriteE,
    input [1:0] ResultSrcE,
    input BranchE,
    input [3:0] ALUControlE,
    input [31:0] RD1_E,
    input [31:0] RD2_E,
    input [31:0] Imm_Ext_E,
    input [4:0] RD_E,
    input [31:0] PCE,
    input [31:0] PCPlus4E,
    input [31:0] ResultW,
    input [1:0] ForwardA_E,
    input [1:0] ForwardB_E,
    output PCSrcE,
    output RegWriteM,
    output MemWriteM,
    output [1:0]ResultSrcM,
    output [4:0] RD_M,
    output [31:0] PCPlus4M,
    output [31:0] WriteDataM,
    output [31:0] ALU_ResultM,
    output [31:0] PCTargetE
    );

wire [31:0] Src_A, Src_B_interim, Src_B;
wire [31:0] ResultE;
wire ZeroE;

reg RegWriteE_r, MemWriteE_r;
reg [1:0] ResultSrcE_r;
reg [4:0] RD_E_r;
reg [31:0] PCPlus4E_r, RD2_E_r, ResultE_r;

Mux_3_by_1 srca_mux(
    .a(RD1_E),
    .b(ResultW),
    .c(ALU_ResultM),
    .s(ForwardA_E),
    .d(Src_A)
    );

Mux_3_by_1 srcb_mux(
    .a(RD2_E),
    .b(ResultW),
    .c(ALU_ResultM),
    .s(ForwardB_E),
    .d(Src_B_interim)
    );

Mux alu_src_mux(
    .a(Src_B_interim),
    .b(Imm_Ext_E),
    .s(ALUSrcE),
    .c(Src_B)
    );

alu ALU(
        .A(Src_A),
        .B(Src_B),
        .ALUctrl(ALUControlE),
        .result(ResultE),
        .zero(ZeroE)
    );

PC_Adder branch_adder(
    .a(PCE),
    .b(Imm_Ext_E),
    .c(PCTargetE)
    );

always @(posedge clk or posedge rst) begin
    if(rst) begin
        RegWriteE_r <= 1'b0;
        MemWriteE_r <= 1'b0;
        ResultSrcE_r <= 2'b00;
        RD_E_r <= 5'h00;
        PCPlus4E_r <= 32'h00000000;
        RD2_E_r <= 32'h00000000;
        ResultE_r <= 32'h00000000;
    end
    else begin
        RegWriteE_r <= RegWriteE;
        MemWriteE_r <= MemWriteE;
        ResultSrcE_r <= ResultSrcE;
        RD_E_r <= RD_E;
        PCPlus4E_r <= PCPlus4E;
        RD2_E_r <= Src_B_interim;
        ResultE_r <= ResultE;
    end
end

assign PCSrcE = ZeroE & BranchE;
assign RegWriteM = RegWriteE_r;
assign MemWriteM = MemWriteE_r;
assign ResultSrcM = ResultSrcE_r;
assign RD_M = RD_E_r;
assign PCPlus4M = PCPlus4E_r;
assign WriteDataM = RD2_E_r;
assign ALU_ResultM = ResultE_r;

endmodule

module fetch_cycle(
    input clk,
    input rst,
    input StallF, 
    input StallD, 
    input PCSrcE,
    input [31:0] PCTargetE,
    output [31:0] InstrD,
    output [31:0] PCD,
    output [31:0] PCPlus4D
    );

wire [31:0] PC_F, PCF, PCPlus4F;
wire [31:0] InstrF;
reg [31:0] InstrF_reg;
reg [31:0] PCF_reg, PCPlus4F_reg;

wire PC_en;
assign PC_en = !StallF; // PC stalls if StallF is high

wire FD_reg_en;
assign FD_reg_en = !StallD; // F/D register stalls if StallD is high

Mux PC_MUX (
    .a(PCPlus4F),
    .b(PCTargetE),
    .s(PCSrcE),
    .c(PC_F)
    );

PC Program_Counter (
    .clk(clk),
    .rst(rst),
    .en(PC_en), // <-- ADD THIS
    .PC(PCF),
    .PC_Next(PC_F)
);

Instruction_Memory IMEM (
    .rst(rst),
    .A(PCF),
    .RD(InstrF)
    );

PC_Adder PC_adder (
    .a(PCF),
    .b(32'h00000004),
    .c(PCPlus4F)
    );

always @(posedge clk or posedge rst) begin
    if(rst) begin
        InstrF_reg <= 32'h00000000;
        PCF_reg <= 32'h00000000;
        PCPlus4F_reg <= 32'h00000000;
    end
    else if (FD_reg_en) begin 
        InstrF_reg <= InstrF;
        PCF_reg <= PCF;
        PCPlus4F_reg <= PCPlus4F;
    end
  
end

assign InstrD = InstrF_reg;
assign PCD = PCF_reg;
assign PCPlus4D = PCPlus4F_reg;

endmodule
            
