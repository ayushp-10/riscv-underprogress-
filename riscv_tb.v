`timescale 1ns / 1ps

module riscv32_tb;

    
    reg clk;
    reg rst;

    riscv32 uut (
        .clk(clk),
        .rst(rst)
    );

   
    always #5 clk = ~clk;

    initial begin
    clk = 0;
    rst = 1;
    #20;
        rst = 0;
    #2000;

        
        $finish;
    end

endmodule
