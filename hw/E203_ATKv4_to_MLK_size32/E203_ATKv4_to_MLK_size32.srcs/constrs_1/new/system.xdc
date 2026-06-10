##### create clock #####
set_property -dict {PACKAGE_PIN AG11 IOSTANDARD LVCMOS18} [get_ports CLK100MHZ]
create_clock -period 10.000 -name sys_clk_pin -waveform {0.000 5.000} -add [get_ports CLK100MHZ]
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets CLK100MHZ]

# 对 4.915MHz 分频产生的 32.766kHz 时钟进行衍生时钟约束
# 注意：分频系数为 150。物理源引脚为输入时钟，生成引脚为触发器的输出 Q。
create_generated_clock -name CLK32768KHZ -source [get_pins clk_div32kHz_inst/clk_div_reg/C] -divide_by 150 [get_pins clk_div32kHz_inst/clk_div_reg/Q]


# 作用：忽略两个毫无关联的时钟之间的建立/保持时间检查，仅限制纯布线延迟。
# 这里使用通配符 *clk_div_reg* 来同时匹配原寄存器和 clk_div_reg_replica 副本。
set_max_delay -datapath_only -from [get_cells clk_div32kHz_inst/clk_div_reg*] -to [get_cells dut/u_e203_subsys_top/u_e203_subsys_main/u_e203_subsys_perips/u_perips_apb_pwm/u_tim3/u_in_stage/r_ls_clk_sync_reg*] 62.500

# set_property -dict { PACKAGE_PIN Y18 IOSTANDARD LVCMOS18 } [get_ports { CLK32768KHZ }];
# create_clock -add -name sys_clk_pin -period 30517.58 -waveform {0 15258.79} [get_ports {CLK32768KHZ}];

set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets IOBUF_jtag_TCK/O]


##### rst define #####
set_property -dict {PACKAGE_PIN AM12 IOSTANDARD LVCMOS18} [get_ports fpga_rst]
set_property -dict {PACKAGE_PIN AL12 IOSTANDARD LVCMOS18} [get_ports mcu_rst]


# # ##### spi0 define #####
# set_property -dict {PACKAGE_PIN H20 IOSTANDARD LVCMOS18} [get_ports qspi0_cs]
# set_property -dict {PACKAGE_PIN M21 IOSTANDARD LVCMOS18} [get_ports qspi0_sck]
# set_property -dict {PACKAGE_PIN J22 IOSTANDARD LVCMOS18} [get_ports {qspi0_dq[3]}]
# set_property -dict {PACKAGE_PIN L19 IOSTANDARD LVCMOS18} [get_ports {qspi0_dq[2]}]
# set_property -dict {PACKAGE_PIN N20 IOSTANDARD LVCMOS18} [get_ports {qspi0_dq[1]}]
# set_property -dict {PACKAGE_PIN N22 IOSTANDARD LVCMOS18} [get_ports {qspi0_dq[0]}]


##### MCU JTAG define #####
set_property -dict {PACKAGE_PIN AK23 IOSTANDARD LVCMOS18} [get_ports mcu_TCK]
set_property -dict {PACKAGE_PIN AH23 IOSTANDARD LVCMOS18} [get_ports mcu_TMS]
set_property -dict {PACKAGE_PIN AJ24 IOSTANDARD LVCMOS18} [get_ports mcu_TDI]
set_property -dict {PACKAGE_PIN AL23 IOSTANDARD LVCMOS18} [get_ports mcu_TDO]
set_property KEEPER true [get_ports mcu_TMS]


# ##### PMU define #####
# set_property -dict { PACKAGE_PIN U15 IOSTANDARD LVCMOS18 } [get_ports pmu_paden ]
# set_property -dict { PACKAGE_PIN V15 IOSTANDARD LVCMOS18 } [get_ports pmu_padrst]
# set_property -dict { PACKAGE_PIN N15 IOSTANDARD LVCMOS18 } [get_ports mcu_wakeup]


##### gpioA define #####
## sw_in 5 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AE18 IOSTANDARD LVCMOS18} [get_ports {gpioA[31]}]
## sw_in 4 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AF18 IOSTANDARD LVCMOS18} [get_ports {gpioA[30]}]
## sw_in 3 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AD19 IOSTANDARD LVCMOS18} [get_ports {gpioA[29]}]
## sw_in 2 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AD18 IOSTANDARD LVCMOS18} [get_ports {gpioA[28]}]
## sw_in 1 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AE17 IOSTANDARD LVCMOS18} [get_ports {gpioA[27]}]
## sw_in 0 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AF17 IOSTANDARD LVCMOS18} [get_ports {gpioA[26]}]

## LED 5 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AE16 IOSTANDARD LVCMOS18} [get_ports {gpioA[25]}]
## LED 4 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AE15 IOSTANDARD LVCMOS18} [get_ports {gpioA[24]}]
## LED 3 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AG15 IOSTANDARD LVCMOS18} [get_ports {gpioA[23]}]
## LED 2 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AG14 IOSTANDARD LVCMOS18} [get_ports {gpioA[22]}]
## LED 1 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AH18 IOSTANDARD LVCMOS18} [get_ports {gpioA[21]}]
## LED 0 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AH17 IOSTANDARD LVCMOS18} [get_ports {gpioA[20]}]

## CH340_RX
set_property -dict {PACKAGE_PIN AN21 IOSTANDARD LVCMOS18} [get_ports {gpioA[19]}]
## CH340_TX
set_property -dict {PACKAGE_PIN AM20 IOSTANDARD LVCMOS18} [get_ports {gpioA[18]}]

## UART TX
set_property -dict {PACKAGE_PIN AK31 IOSTANDARD LVCMOS18} [get_ports {gpioA[17]}]
## UART RX
set_property -dict {PACKAGE_PIN AK32 IOSTANDARD LVCMOS18} [get_ports {gpioA[16]}]

## EEPROM SDA
set_property -dict {PACKAGE_PIN AK30 IOSTANDARD LVCMOS18} [get_ports {gpioA[15]}]
## EEPROM SCL
set_property -dict {PACKAGE_PIN AM34 IOSTANDARD LVCMOS18} [get_ports {gpioA[14]}]

## Ext_IO0 --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AK17 IOSTANDARD LVCMOS18} [get_ports {gpioA[13]}]
## TFT rs --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AK16 IOSTANDARD LVCMOS18} [get_ports {gpioA[12]}]
## TFT sdo MISO --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AD16 IOSTANDARD LVCMOS18} [get_ports {gpioA[11]}]
## TFT sdi MOSI --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AD15 IOSTANDARD LVCMOS18} [get_ports {gpioA[10]}]
## TFT cs --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AN18 IOSTANDARD LVCMOS18} [get_ports {gpioA[9]}]
## TFT scl --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AN17 IOSTANDARD LVCMOS18} [get_ports {gpioA[8]}]
## key_in C --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AL18 IOSTANDARD LVCMOS18} [get_ports {gpioA[7]}]
## key_in R --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AL17 IOSTANDARD LVCMOS18} [get_ports {gpioA[6]}]
## key_in L --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AM16 IOSTANDARD LVCMOS18} [get_ports {gpioA[5]}]
## key_in D --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AM15 IOSTANDARD LVCMOS18} [get_ports {gpioA[4]}]
## key_in U --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AK15 IOSTANDARD LVCMOS18} [get_ports {gpioA[3]}]
## RGB B --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AL15 IOSTANDARD LVCMOS18} [get_ports {gpioA[2]}]
## RGB G --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AG19 IOSTANDARD LVCMOS18} [get_ports {gpioA[1]}]
## RGB R --- random assign, not connected to any physical pin
set_property -dict {PACKAGE_PIN AH19 IOSTANDARD LVCMOS18} [get_ports {gpioA[0]}]


set_property -dict {PACKAGE_PIN AN22 IOSTANDARD LVCMOS18} [get_ports fep_oe]
set_property -dict {PACKAGE_PIN AL22 IOSTANDARD LVCMOS18} [get_ports {fep_power[0]}]
set_property -dict {PACKAGE_PIN AK22 IOSTANDARD LVCMOS18} [get_ports {fep_power[1]}]
set_property -dict {PACKAGE_PIN AH22 IOSTANDARD LVCMOS18} [get_ports {fep_power[2]}]
set_property -dict {PACKAGE_PIN AJ23 IOSTANDARD LVCMOS18} [get_ports {fep_power[3]}]
set_property -dict {PACKAGE_PIN AL20 IOSTANDARD LVCMOS18} [get_ports {fep_power[4]}]
set_property -dict {PACKAGE_PIN AM21 IOSTANDARD LVCMOS18} [get_ports {fep_power[5]}]


# ##### gpioB define #####
# set_property -dict { PACKAGE_PIN Y21  IOSTANDARD LVCMOS18 } [get_ports {gpioB[31]}]
# set_property -dict { PACKAGE_PIN AA21 IOSTANDARD LVCMOS18 } [get_ports {gpioB[30]}]
# set_property -dict { PACKAGE_PIN AB21 IOSTANDARD LVCMOS18 } [get_ports {gpioB[29]}]
# set_property -dict { PACKAGE_PIN AA20 IOSTANDARD LVCMOS18 } [get_ports {gpioB[28]}]
# set_property -dict { PACKAGE_PIN AA18 IOSTANDARD LVCMOS18 } [get_ports {gpioB[27]}]
# set_property -dict { PACKAGE_PIN AB20 IOSTANDARD LVCMOS18 } [get_ports {gpioB[26]}]
# set_property -dict { PACKAGE_PIN AA19 IOSTANDARD LVCMOS18 } [get_ports {gpioB[25]}]
# set_property -dict { PACKAGE_PIN AB18 IOSTANDARD LVCMOS18 } [get_ports {gpioB[24]}]
# set_property -dict { PACKAGE_PIN W20  IOSTANDARD LVCMOS18 } [get_ports {gpioB[23]}]
# set_property -dict { PACKAGE_PIN V19  IOSTANDARD LVCMOS18 } [get_ports {gpioB[22]}]
# set_property -dict { PACKAGE_PIN Y19  IOSTANDARD LVCMOS18 } [get_ports {gpioB[21]}]
# set_property -dict { PACKAGE_PIN U17  IOSTANDARD LVCMOS18 } [get_ports {gpioB[20]}]
# set_property -dict { PACKAGE_PIN AB22 IOSTANDARD LVCMOS18 } [get_ports {gpioB[19]}]
# set_property -dict { PACKAGE_PIN V20  IOSTANDARD LVCMOS18 } [get_ports {gpioB[18]}]
# set_property -dict { PACKAGE_PIN U18  IOSTANDARD LVCMOS18 } [get_ports {gpioB[17]}]
# set_property -dict { PACKAGE_PIN R18  IOSTANDARD LVCMOS18 } [get_ports {gpioB[16]}]
# set_property -dict { PACKAGE_PIN V17  IOSTANDARD LVCMOS18 } [get_ports {gpioB[15]}]
# set_property -dict { PACKAGE_PIN P14  IOSTANDARD LVCMOS18 } [get_ports {gpioB[14]}]
# set_property -dict { PACKAGE_PIN V18  IOSTANDARD LVCMOS18 } [get_ports {gpioB[13]}]
# set_property -dict { PACKAGE_PIN W17  IOSTANDARD LVCMOS18 } [get_ports {gpioB[12]}]
# set_property -dict { PACKAGE_PIN W21  IOSTANDARD LVCMOS18 } [get_ports {gpioB[11]}]
# set_property -dict { PACKAGE_PIN V22  IOSTANDARD LVCMOS18 } [get_ports {gpioB[10]}]
# set_property -dict { PACKAGE_PIN W22  IOSTANDARD LVCMOS18 } [get_ports {gpioB[9]}]
# set_property -dict { PACKAGE_PIN Y22  IOSTANDARD LVCMOS18 } [get_ports {gpioB[8]}]
# set_property -dict { PACKAGE_PIN U20  IOSTANDARD LVCMOS18 } [get_ports {gpioB[7]}]
# set_property -dict { PACKAGE_PIN N13  IOSTANDARD LVCMOS18 } [get_ports {gpioB[6]}]
# set_property -dict { PACKAGE_PIN T20  IOSTANDARD LVCMOS18 } [get_ports {gpioB[5]}]
# set_property -dict { PACKAGE_PIN R19  IOSTANDARD LVCMOS18 } [get_ports {gpioB[4]}]
# set_property -dict { PACKAGE_PIN P19  IOSTANDARD LVCMOS18 } [get_ports {gpioB[3]}]
# set_property -dict { PACKAGE_PIN P20  IOSTANDARD LVCMOS18 } [get_ports {gpioB[2]}]
# set_property -dict { PACKAGE_PIN T21  IOSTANDARD LVCMOS18 } [get_ports {gpioB[1]}]
# set_property -dict { PACKAGE_PIN U21  IOSTANDARD LVCMOS18 } [get_ports {gpioB[0]}]


#############SPI Configurate Setting##################
set_property BITSTREAM.CONFIG.SPI_BUSWIDTH 4 [current_design]
set_property CONFIG_MODE SPIx4 [current_design]
set_property BITSTREAM.CONFIG.CONFIGRATE 50 [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property BITSTREAM.CONFIG.SPI_FALL_EDGE Yes [current_design]
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]

# create_pblock pblock_ifu_itcm
# add_cells_to_pblock [get_pblocks pblock_ifu_itcm] [get_cells -quiet [list dut/u_e203_subsys_top/u_e203_subsys_main/u_e203_cpu_top/u_e203_cpu/u_e203_core/u_e203_ifu dut/u_e203_subsys_top/u_e203_subsys_main/u_e203_cpu_top/u_e203_srams/u_e203_itcm_ram]]
# resize_pblock [get_pblocks pblock_ifu_itcm] -add {SLICE_X40Y50:SLICE_X81Y124}
# resize_pblock [get_pblocks pblock_ifu_itcm] -add {DSP48_X1Y20:DSP48_X1Y49}
# resize_pblock [get_pblocks pblock_ifu_itcm] -add {RAMB18_X2Y20:RAMB18_X3Y49}
# resize_pblock [get_pblocks pblock_ifu_itcm] -add {RAMB36_X2Y10:RAMB36_X3Y24}
