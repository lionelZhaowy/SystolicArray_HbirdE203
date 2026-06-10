`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/03/12 10:28:05
// Design Name: 
// Module Name: SPA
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


module Systolic_Array #(
    parameter DI_WIDTH = 8,
    parameter DO_WIDTH = 32,
    parameter ARRAY_SIZE = 16
)(
    input wire clk,
    input wire rstn,
    input wire weight_valid,
    input wire activation_valid,   

    input wire [ARRAY_SIZE * DI_WIDTH - 1 : 0] activation_in,
    input wire [ARRAY_SIZE * DI_WIDTH - 1 : 0] weight_in,

    output wire [ARRAY_SIZE * DO_WIDTH - 1 : 0] partial_sum_out,
    
    output wire psum_valid,        
    output reg  psum_error         
);

    wire signed [DI_WIDTH-1:0] act_wire  [0:ARRAY_SIZE-1][0:ARRAY_SIZE];
    wire signed [DI_WIDTH-1:0] wt_wire   [0:ARRAY_SIZE][0:ARRAY_SIZE-1];
    wire signed [DO_WIDTH-1:0] psum_wire [0:ARRAY_SIZE][0:ARRAY_SIZE-1];

    // ==========================================
    // 1. Valid 信号延迟流水线 (生成 psum_valid)
    // ==========================================
    reg [ARRAY_SIZE-1:0] valid_shift_reg;

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            valid_shift_reg <= 0;
        end else begin
            valid_shift_reg <= {valid_shift_reg[ARRAY_SIZE-2:0], activation_valid};
        end
    end
    assign psum_valid = valid_shift_reg[ARRAY_SIZE-1];

    // ==========================================
    // 2. 周期数安全监测器 (生成 psum_error)
    // ==========================================
    reg [31:0] act_val_cnt; // 【优化】扩展为32位，支持极长的数据流 (Batching)
    reg        act_val_d1;  

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            act_val_cnt <= 0;
            act_val_d1 <= 0;
            psum_error <= 0;
        end else begin
            act_val_d1 <= activation_valid;

            if (activation_valid) begin
                if (!act_val_d1) begin
                    // 刚拉高 (上升沿)：重新计数，清除之前的错误状态
                    act_val_cnt <= 1;
                    psum_error <= 0;
                end else begin
                    // 持续高电平：计数累加。
                    // 【修正】移除上限报错，允许连续流和无缝衔接
                    act_val_cnt <= act_val_cnt + 1;
                end
            end

            // 下降沿检测：仅检查数据流是否过早意外断开
            if (!activation_valid && act_val_d1) begin
                // 【修正】如果输入周期短于一个完整矩阵的最小倾斜周期 (2N-1)，则认为是异常断流
                if (act_val_cnt < (ARRAY_SIZE * 2 - 1)) begin
                    psum_error <= 1'b1;
                end
            end
        end
    end

    // ==========================================
    // 3. 脉动阵列网格例化 ARRAY_SIZE-1-
    // ==========================================
    genvar i, j;
    generate
        for (i = 0; i < ARRAY_SIZE; i = i + 1) begin : edge_connections
            assign act_wire[i][0] = activation_in[(i*DI_WIDTH) +: DI_WIDTH];
            assign wt_wire[0][ARRAY_SIZE-1-i] = weight_in[(i*DI_WIDTH) +: DI_WIDTH];
            assign psum_wire[0][i] = 0; 
            assign partial_sum_out[(i*DO_WIDTH) +: DO_WIDTH] = psum_wire[ARRAY_SIZE][i];
        end

        for (i = 0; i < ARRAY_SIZE; i = i + 1) begin : row
            for (j = 0; j < ARRAY_SIZE; j = j + 1) begin : col
                SPE #(
                    .DI_WIDTH(DI_WIDTH),
                    .DO_WIDTH(DO_WIDTH)
                ) u_pe (
                    .clk(clk),
                    .rstn(rstn),
                    .weight_valid(weight_valid),
                    .weight_i(wt_wire[i][j]),           
                    .activation_i(act_wire[i][j]),      
                    .partial_sum_i(psum_wire[i][j]),    
                    .weight_o(wt_wire[i+1][j]),         
                    .activation_o(act_wire[i][j+1]),    
                    .partial_sum_o(psum_wire[i+1][j])   
                );
            end
        end
    endgenerate

endmodule