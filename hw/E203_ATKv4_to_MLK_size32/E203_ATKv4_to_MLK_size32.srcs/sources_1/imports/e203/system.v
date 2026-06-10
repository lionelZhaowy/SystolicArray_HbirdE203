`timescale 1ns/1ps

module system
(
	// FEP
	output fep_oe,
	output [5:0] fep_power,
	// Clocks and resets
	input wire CLK100MHZ,//GCLK-W19
	// input wire CLK32768KHZ,//RTC_CLK-Y18

	input wire fpga_rst,//FPGA_RESET-T6
	input wire mcu_rst,//MCU_RESET-P20


	// // Dedicated QSPI interface
	// output wire qspi0_cs,
	// output wire qspi0_sck,
	// inout wire [3:0] qspi0_dq,
							
	//gpioA
	inout wire [31:0] gpioA,//GPIOA00~GPIOA31

	// //gpioB
	// inout wire [31:0] gpioB,//GPIOB00~GPIOB31

	// JD (used for JTAG connection)
	inout wire mcu_TDO,//MCU_TDO-N17
	inout wire mcu_TCK,//MCU_TCK-P15 
	inout wire mcu_TDI,//MCU_TDI-T18
	inout wire mcu_TMS//MCU_TMS-P17

	//pmu_wakeup
	// inout wire pmu_paden,  //PMU_VDDPADEN
	// inout wire pmu_padrst, //PMU_VADDPARST
	// inout wire mcu_wakeup  //MCU_WAKE
);
	assign fep_oe = 1'b0;
	assign fep_power = 6'b111111;

	wire mmcm_locked;


	wire ck_rst;

	// All wires connected to the chip top
	wire dut_clock;
	wire dut_reset;

	wire dut_io_pads_jtag_TCK_i_ival;
	wire dut_io_pads_jtag_TMS_i_ival;
	wire dut_io_pads_jtag_TMS_o_oval;
	wire dut_io_pads_jtag_TMS_o_oe;
	wire dut_io_pads_jtag_TMS_o_ie;
	wire dut_io_pads_jtag_TMS_o_pue;
	wire dut_io_pads_jtag_TMS_o_ds;
	wire dut_io_pads_jtag_TDI_i_ival;
	wire dut_io_pads_jtag_TDO_o_oval;
	wire dut_io_pads_jtag_TDO_o_oe;

	wire [32-1:0] dut_io_pads_gpioA_i_ival;
	wire [32-1:0] dut_io_pads_gpioA_o_oval;
	wire [32-1:0] dut_io_pads_gpioA_o_oe;

	// wire [32-1:0] dut_io_pads_gpioB_i_ival;
	// wire [32-1:0] dut_io_pads_gpioB_o_oval;
	// wire [32-1:0] dut_io_pads_gpioB_o_oe;

	wire dut_io_pads_qspi0_sck_o_oval;
	wire dut_io_pads_qspi0_cs_0_o_oval;
	wire dut_io_pads_qspi0_dq_0_i_ival;
	wire dut_io_pads_qspi0_dq_0_o_oval;
	wire dut_io_pads_qspi0_dq_0_o_oe;
	wire dut_io_pads_qspi0_dq_1_i_ival;
	wire dut_io_pads_qspi0_dq_1_o_oval;
	wire dut_io_pads_qspi0_dq_1_o_oe;
	wire dut_io_pads_qspi0_dq_2_i_ival;
	wire dut_io_pads_qspi0_dq_2_o_oval;
	wire dut_io_pads_qspi0_dq_2_o_oe;
	wire dut_io_pads_qspi0_dq_3_i_ival;
	wire dut_io_pads_qspi0_dq_3_o_oval;
	wire dut_io_pads_qspi0_dq_3_o_oe;


	wire dut_io_pads_aon_erst_n_i_ival;
	// wire dut_io_pads_aon_pmu_dwakeup_n_i_ival;
	// wire dut_io_pads_aon_pmu_vddpaden_o_oval;
	// wire dut_io_pads_aon_pmu_padrst_o_oval ;
	wire dut_io_pads_bootrom_n_i_ival;
	wire dut_io_pads_dbgmode0_n_i_ival;
	wire dut_io_pads_dbgmode1_n_i_ival;
	wire dut_io_pads_dbgmode2_n_i_ival;

	//=================================================
	// Clock & Reset
	wire clk_8388;
	wire clk_16M;
	wire clk_4M;
	wire CLK32768KHZ;

	ip_mmcm ip_mmcm_inst(
		// Clock out ports
		.clk_out1(clk_16M),    // output clk_out1 16MHz
		.clk_out2(clk_4M),     // output clk_out2 4.915MHz
		// Status and control signals
		.resetn(ck_rst), // input resetn
		.locked(mmcm_locked),       // output locked
		// Clock in ports
		.clk_in1(CLK100MHZ)      // input clk_in1
	);

	clk_div32kHz  clk_div32kHz_inst (
		.CLK4MHZ(clk_4M),
		.rst_n(mmcm_locked),
		.clk_div(CLK32768KHZ)
	);

	assign ck_rst = fpga_rst & mcu_rst;

	//=================================================
	// SPI0 Interface

	wire [3:0] qspi0_ui_dq_o; 
	wire [3:0] qspi0_ui_dq_oe;
	wire [3:0] qspi0_ui_dq_i;

	// PULLUP qspi0_pullup[3:0]
	// (
	// 	.O(qspi0_dq)
	// );

	// IOBUF qspi0_iobuf[3:0]
	// (
	// 	.IO(qspi0_dq),
	// 	.O(qspi0_ui_dq_i),
	// 	.I(qspi0_ui_dq_o),
	// 	.T(~qspi0_ui_dq_oe)
	// );


	//=================================================
	// IOBUF instantiation for GPIOs

	IOBUF
	#(
		.DRIVE(12),
		.IBUF_LOW_PWR("TRUE"),
		.IOSTANDARD("DEFAULT"),
		.SLEW("SLOW")
	)
	gpioA_iobuf[31:0]
	(
		.O(dut_io_pads_gpioA_i_ival),
		.IO(gpioA),
		.I(dut_io_pads_gpioA_o_oval),
		.T(~dut_io_pads_gpioA_o_oe)
	);

	// IOBUF
	// #(
	// 	.DRIVE(12),
	// 	.IBUF_LOW_PWR("TRUE"),
	// 	.IOSTANDARD("DEFAULT"),
	// 	.SLEW("SLOW")
	// )
	// gpioB_iobuf[31:0]
	// (
	// 	.O(dut_io_pads_gpioB_i_ival),
	// 	.IO(gpioB),
	// 	.I(dut_io_pads_gpioB_o_oval),
	// 	.T(~dut_io_pads_gpioB_o_oe)
	// );
	//=================================================
	// JTAG IOBUFs

	wire iobuf_jtag_TCK_o;
	IOBUF
	#(
		.DRIVE(12),
		.IBUF_LOW_PWR("TRUE"),
		.IOSTANDARD("DEFAULT"),
		.SLEW("SLOW")
	)
	IOBUF_jtag_TCK
	(
		.O(iobuf_jtag_TCK_o),
		.IO(mcu_TCK),
		.I(1'b0),
		.T(1'b1)
	);
	assign dut_io_pads_jtag_TCK_i_ival = iobuf_jtag_TCK_o ;
	PULLUP pullup_TCK (.O(mcu_TCK));

	wire iobuf_jtag_TMS_o;
	IOBUF
	#(
		.DRIVE(12),
		.IBUF_LOW_PWR("TRUE"),
		.IOSTANDARD("DEFAULT"),
		.SLEW("SLOW")
	)
	IOBUF_jtag_TMS
	(
		.O(iobuf_jtag_TMS_o),
		.IO(mcu_TMS),
		.I(1'b0),
		.T(1'b1)
	);
	assign dut_io_pads_jtag_TMS_i_ival = iobuf_jtag_TMS_o;
	PULLUP pullup_TMS (.O(mcu_TMS));

	IOBUF
	#(
		.DRIVE(12),
		.IBUF_LOW_PWR("TRUE"),
		.IOSTANDARD("DEFAULT"),
		.SLEW("SLOW")
	)
	IOBUF_jtag_TDI
	(
		.O(dut_io_pads_jtag_TDI_i_ival),
		.IO(mcu_TDI),
		.I(1'b0),
		.T(1'b1)
	);

	PULLUP pullup_TDI (.O(mcu_TDI));

	wire iobuf_jtag_TDO_o;
	IOBUF
	#(
		.DRIVE(12),
		.IBUF_LOW_PWR("TRUE"),
		.IOSTANDARD("DEFAULT"),
		.SLEW("SLOW")
	)
	IOBUF_jtag_TDO
	(
		.O(iobuf_jtag_TDO_o),
		.IO(mcu_TDO),
		.I(dut_io_pads_jtag_TDO_o_oval),
		.T(~dut_io_pads_jtag_TDO_o_oe)
	);

	// wire iobuf_jtag_TRST_n_o;
	// IOBUF
	// #(
	//  .DRIVE(12),
	//  .IBUF_LOW_PWR("TRUE"),
	//  .IOSTANDARD("DEFAULT"),
	//  .SLEW("SLOW")
	// )

	//=================================================
	// Assignment of IOBUF "IO" pins to package pins

	// Pins IO0-IO13
	// Shield header row 0: PD0-PD7

	// Use the LEDs for some more useful debugging things.
	// assign pmu_paden  = dut_io_pads_aon_pmu_vddpaden_o_oval;  
	// assign pmu_padrst = dut_io_pads_aon_pmu_padrst_o_oval;		

	//==================model select===================
	// 0:internal ROM    (0x0000_1000)~0x0000_1FFFF
	// 1:from QSPI_FLASH (0x2000_0000)
	assign dut_io_pads_bootrom_n_i_ival  = 1'b0;
	//=================================================
	assign dut_io_pads_dbgmode0_n_i_ival = 1'b1;
	assign dut_io_pads_dbgmode1_n_i_ival = 1'b1;
	assign dut_io_pads_dbgmode2_n_i_ival = 1'b1;
	//

	e203_soc_top dut
	(
    	//System CLOCK
		.hfextclk(clk_16M),
		.hfxoscen(),

    	//RTC CLOCK
		.lfextclk(CLK32768KHZ), 
		.lfxoscen(),

    	//JTAG
		// Note: this is the real SoC top AON domain slow clock
		.io_pads_jtag_TCK_i_ival(dut_io_pads_jtag_TCK_i_ival),
		.io_pads_jtag_TMS_i_ival(dut_io_pads_jtag_TMS_i_ival),
		.io_pads_jtag_TDI_i_ival(dut_io_pads_jtag_TDI_i_ival),
		.io_pads_jtag_TDO_o_oval(dut_io_pads_jtag_TDO_o_oval),
		.io_pads_jtag_TDO_o_oe  (dut_io_pads_jtag_TDO_o_oe),

    	//GPIO A
		.io_pads_gpioA_i_ival(dut_io_pads_gpioA_i_ival),
		.io_pads_gpioA_o_oval(dut_io_pads_gpioA_o_oval),
		.io_pads_gpioA_o_oe  (dut_io_pads_gpioA_o_oe),

    	//GPIO B
		// .io_pads_gpioB_i_ival(dut_io_pads_gpioB_i_ival),
		// .io_pads_gpioB_o_oval(dut_io_pads_gpioB_o_oval),
		// .io_pads_gpioB_o_oe  (dut_io_pads_gpioB_o_oe),
		.io_pads_gpioB_i_ival(),
		.io_pads_gpioB_o_oval(),
		.io_pads_gpioB_o_oe  (),

    	//QPSI
		.io_pads_qspi0_sck_o_oval (dut_io_pads_qspi0_sck_o_oval),
		.io_pads_qspi0_cs_0_o_oval(dut_io_pads_qspi0_cs_0_o_oval),
		.io_pads_qspi0_dq_0_i_ival(dut_io_pads_qspi0_dq_0_i_ival),
		.io_pads_qspi0_dq_0_o_oval(dut_io_pads_qspi0_dq_0_o_oval),
		.io_pads_qspi0_dq_0_o_oe  (dut_io_pads_qspi0_dq_0_o_oe),
		.io_pads_qspi0_dq_1_i_ival(dut_io_pads_qspi0_dq_1_i_ival),
		.io_pads_qspi0_dq_1_o_oval(dut_io_pads_qspi0_dq_1_o_oval),
		.io_pads_qspi0_dq_1_o_oe  (dut_io_pads_qspi0_dq_1_o_oe),
		.io_pads_qspi0_dq_2_i_ival(dut_io_pads_qspi0_dq_2_i_ival),
		.io_pads_qspi0_dq_2_o_oval(dut_io_pads_qspi0_dq_2_o_oval),
		.io_pads_qspi0_dq_2_o_oe  (dut_io_pads_qspi0_dq_2_o_oe),
		.io_pads_qspi0_dq_3_i_ival(dut_io_pads_qspi0_dq_3_i_ival),
		.io_pads_qspi0_dq_3_o_oval(dut_io_pads_qspi0_dq_3_o_oval),
		.io_pads_qspi0_dq_3_o_oe  (dut_io_pads_qspi0_dq_3_o_oe),

    	//RST_N
		// Note: this is the real SoC top level reset signal
		.io_pads_aon_erst_n_i_ival(ck_rst),
		
    	//PMU
		// .io_pads_aon_pmu_dwakeup_n_i_ival(dut_io_pads_aon_pmu_dwakeup_n_i_ival),
		// .io_pads_aon_pmu_vddpaden_o_oval(dut_io_pads_aon_pmu_vddpaden_o_oval),
		// .io_pads_aon_pmu_padrst_o_oval    (dut_io_pads_aon_pmu_padrst_o_oval ),
		.io_pads_aon_pmu_dwakeup_n_i_ival(),
		.io_pads_aon_pmu_vddpaden_o_oval(),
		.io_pads_aon_pmu_padrst_o_oval  (),

		.io_pads_bootrom_n_i_ival       (dut_io_pads_bootrom_n_i_ival),

		.io_pads_dbgmode0_n_i_ival       (dut_io_pads_dbgmode0_n_i_ival),
		.io_pads_dbgmode1_n_i_ival       (dut_io_pads_dbgmode1_n_i_ival),
		.io_pads_dbgmode2_n_i_ival       (dut_io_pads_dbgmode2_n_i_ival) 
	);

	// Assign reasonable values to otherwise unconnected inputs to chip top

	// wire iobuf_dwakeup_o;
	// IOBUF
	// #(
	// 	.DRIVE(12),
	// 	.IBUF_LOW_PWR("TRUE"),
	// 	.IOSTANDARD("DEFAULT"),
	// 	.SLEW("SLOW")
	// )
	// IOBUF_dwakeup_n
	// (
	// 	.O(iobuf_dwakeup_o),
	// 	.IO(mcu_wakeup),
	// 	.I(1'b1),
	// 	.T(1'b1)
	// );
	// assign dut_io_pads_aon_pmu_dwakeup_n_i_ival = (~iobuf_dwakeup_o);



	// assign dut_io_pads_aon_pmu_vddpaden_i_ival = 1'b1;

	// assign qspi0_sck = dut_io_pads_qspi0_sck_o_oval;
	// assign qspi0_cs  = dut_io_pads_qspi0_cs_0_o_oval;
	// assign qspi0_ui_dq_o = {
	// 	dut_io_pads_qspi0_dq_3_o_oval,
	// 	dut_io_pads_qspi0_dq_2_o_oval,
	// 	dut_io_pads_qspi0_dq_1_o_oval,
	// 	dut_io_pads_qspi0_dq_0_o_oval
	// };
	// assign qspi0_ui_dq_oe = {
	// 	dut_io_pads_qspi0_dq_3_o_oe,
	// 	dut_io_pads_qspi0_dq_2_o_oe,
	// 	dut_io_pads_qspi0_dq_1_o_oe,
	// 	dut_io_pads_qspi0_dq_0_o_oe
	// };
	// assign dut_io_pads_qspi0_dq_0_i_ival = qspi0_ui_dq_i[0];
	// assign dut_io_pads_qspi0_dq_1_i_ival = qspi0_ui_dq_i[1];
	// assign dut_io_pads_qspi0_dq_2_i_ival = qspi0_ui_dq_i[2];
	// assign dut_io_pads_qspi0_dq_3_i_ival = qspi0_ui_dq_i[3];

endmodule


