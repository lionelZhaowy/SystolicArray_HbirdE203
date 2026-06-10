`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2025/12/25 16:08:00
// Design Name: 
// Module Name: clk_div32kHz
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
// 4.915MHz/150=32766.6 HZ,作为常开域时钟

module clk_div32kHz(
    input CLK4MHZ,
    input rst_n,
    output reg clk_div
    );

    reg [6:0] cnt;

    always @(posedge CLK4MHZ or negedge rst_n) begin
        if(!rst_n) begin
            cnt <= 7'd0;
            clk_div <= 1'b0;
        end
        else begin
            if(cnt == 7'd74) begin //150/2-1=74
                cnt <= 7'd0;
                clk_div <= ~clk_div;
            end
            else begin
                cnt <= cnt + 7'd1;
                clk_div <= clk_div;
            end
        end
    end

endmodule
