# FPGA 工程

用 Vivado 2020.2 打开本板的 XPR。ATK 保留了 `v2` 工程名，当前 RTL 已实现最终五条 NICE 指令。两板运行同一套 woCopy 软件，编译时按阵列尺寸选固件。

| 板卡与工程 | FPGA | 输入 → 主时钟 | 阵列与固件 | 历史布线结果 |
|---|---|---|---|---|
| 达芬奇 Lite · [E203_ATK_v2](E203_ATK_v2/E203_ATK_v2.xpr) | XC7A100T-FGG484-2 | 50 → 25 MHz | 16×16，ATK | WNS −1.148 ns，34 个建立时间违例端点 |
| MLK F26 · [E203_ATKv4_to_MLK_size32](E203_ATKv4_to_MLK_size32/E203_ATKv4_to_MLK_size32.xpr) | XCKU060-FFVA1156-2-I | 100 → 50 MHz | 32×32，MLK | WNS +0.051 ns，TNS 0 |

## 按修改对象找文件

| 修改对象 | ATK 16×16 | MLK 32×32 |
|---|---|---|
| 板级时钟、复位和外设连接 | [system.v](E203_ATK_v2/E203_ATK_v2.srcs/sources_1/imports/e203/system.v) | [system.v](E203_ATKv4_to_MLK_size32/E203_ATKv4_to_MLK_size32.srcs/sources_1/imports/e203/system.v) |
| 封装管脚与 IO 电平 | [system.xdc](E203_ATK_v2/E203_ATK_v2.srcs/constrs_1/new/system.xdc) | [system.xdc](E203_ATKv4_to_MLK_size32/E203_ATKv4_to_MLK_size32.srcs/constrs_1/new/system.xdc) |
| 主时钟与 TCM 的 IP 配置 | [IP 目录](E203_ATK_v2/E203_ATK_v2.srcs/sources_1/ip) | [IP 目录](E203_ATKv4_to_MLK_size32/E203_ATKv4_to_MLK_size32.srcs/sources_1/ip) |
| 五指令译码、阵列尺寸与访存 | [NICE 核心](E203_ATK_v2/E203_ATK_v2.srcs/sources_1/imports/e203/subsys/e203_subsys_nice_core.v) | [NICE 核心](E203_ATKv4_to_MLK_size32/E203_ATKv4_to_MLK_size32.srcs/sources_1/imports/e203/subsys/e203_subsys_nice_core.v) |
| ITCM 固件装载与系统仿真 | [系统 TB](E203_ATK_v2/E203_ATK_v2.srcs/sim_1/new/e203_tb_top.v) | [系统 TB](E203_ATKv4_to_MLK_size32/E203_ATKv4_to_MLK_size32.srcs/sim_1/new/e203_tb_top.v) |

## 构建与验证

先按[软件说明](../sw/README.md)生成本板固件。在仓库根目录运行下列命令，按目标替换 ATK 或 MLK。第一条执行实现并生成 bitstream；第二条调用 ModelSim 启动行为仿真。

```sh
vivado -mode batch -source hw/rebuild.tcl -tclargs ATK bit
vivado -mode tcl -source hw/rebuild.tcl -tclargs MLK sim
```

联仿前设置 ModelSim 2020.4 和 `MODELSIM_LIB`。ATK 与 MLK 的 TB 默认读取 `sw/build/ATK/firmware.mem` 和 `sw/build/MLK/firmware.mem`。生成的位流和布线报告在本工程的 `*.runs/impl_1/`。下载 ELF、观察串口及联仿库设置见[项目操作步骤](../README.md)。

3 月 25 日的 MNIST 结果来自板上串口。历史矩阵仿真早于最终演示，最终五指令 MNIST 联仿仍待运行。

[返回项目总入口](../README.md)
