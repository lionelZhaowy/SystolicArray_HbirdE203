// Copyright 1986-2020 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2020.2 (win64) Build 3064766 Wed Nov 18 09:12:45 MST 2020
// Date        : Sun Mar 22 12:46:34 2026
// Host        : LionelZhao running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub
//               d:/Personal_Files/FPGA_prj/MLK_F26/E203_ATKv2_to_MLK/E203_ATKv2_to_MLK.gen/sources_1/ip/blk_mem_dtcm/blk_mem_dtcm_stub.v
// Design      : blk_mem_dtcm
// Purpose     : Stub declaration of top-level module interface
// Device      : xcku060-ffva1156-2-i
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* x_core_info = "blk_mem_gen_v8_4_4,Vivado 2020.2" *)
module blk_mem_dtcm(clka, wea, addra, dina, clkb, enb, addrb, doutb)
/* synthesis syn_black_box black_box_pad_pin="clka,wea[3:0],addra[15:0],dina[31:0],clkb,enb,addrb[15:0],doutb[31:0]" */;
  input clka;
  input [3:0]wea;
  input [15:0]addra;
  input [31:0]dina;
  input clkb;
  input enb;
  input [15:0]addrb;
  output [31:0]doutb;
endmodule
