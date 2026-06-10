`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/03/11 22:56:27
// Design Name: 
// Module Name: SPE
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module SPE#(
    parameter DI_WIDTH = 8,
    parameter DO_WIDTH = 32
)(
    input wire clk,
    input wire rstn,
    input wire weight_valid,
    input wire signed [DI_WIDTH-1:0] weight_i,
    input wire signed [DI_WIDTH-1:0] activation_i,
    input wire signed [DO_WIDTH-1:0] partial_sum_i,
    output wire signed [DI_WIDTH-1:0] weight_o,
    output wire signed [DI_WIDTH-1:0] activation_o,
    output wire signed [DO_WIDTH-1:0] partial_sum_o
);
    reg signed [DI_WIDTH-1:0] weight_reg;
    reg signed [DI_WIDTH-1:0] activation_reg;
    reg signed [DO_WIDTH-1:0] partial_sum_reg;

    // 权重寄存器 (Weight Stationary: 仅在 valid 时更新)
    always @(posedge clk or negedge rstn) begin
        if (!rstn)
            weight_reg <= 0;
        else if(weight_valid)
            weight_reg <= weight_i;
    end

    // 激活值和部分和的流水线寄存器
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            activation_reg <= 0;
            partial_sum_reg <= 0;
        end
        else begin
            activation_reg <= activation_i;
            partial_sum_reg <= partial_sum_i;
        end
    end

    // 将权重和激活值接力传递给下游 PE
    assign weight_o = weight_reg;
    assign activation_o = activation_reg;

    // 乘积累加 (MAC)
    // 显式声明乘法结果宽度，保证符号位正确扩展后再与 32-bit 的 Psum 相加
    wire signed [DI_WIDTH*2-1:0] mult_res = weight_reg * activation_reg;
    assign partial_sum_o = partial_sum_reg + mult_res;

endmodule