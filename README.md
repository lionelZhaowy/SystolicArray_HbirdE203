# E203 AI MCU

E203 通过 NICE 协处理器执行五条自定义指令。固件按层设置再量化与 ReLU 参数（`sparam`），加载偏置与权重（`lybuf`、`lwbuf`），启动矩阵乘（`matmul`），再把结果写回（`sybuf`）。跨行地址由硬件产生。两板使用同一套五层 INT8 MNIST 模型，每批 32 张 28×28 图像。

架构图、指令说明和演示截图见[项目介绍](https://lionelzhaowy.github.io/projects/202602-202603-e203ai/)。复现时请按下表选择板卡和工程。

| 板卡 | Vivado 2020.2 工程 | 主时钟 | 固件目标 |
|---|---|---|---|
| ATK 达芬奇 Lite，XC7A100T-FGG484-2 | [E203_ATK_v2](hw/E203_ATK_v2/E203_ATK_v2.xpr) | 50 MHz 输入，25 MHz 主时钟 | ATK，16×16 |
| MLK F26，XCKU060-FFVA1156-2-I | [E203_ATKv4_to_MLK_size32](hw/E203_ATKv4_to_MLK_size32/E203_ATKv4_to_MLK_size32.xpr) | 100 MHz 输入，50 MHz 主时钟 | MLK，32×32 |

ATK 工程沿用 v2 目录名，内部已经包含开发记录中 v4 阶段的五指令接口。两板共享 [MNIST 软件](sw/NICE_Systolic_MNIST_woCopy/application/main.c)。板卡选择决定阵列尺寸；每批图片数均为 32。

从 [main.c 的五层调用](sw/NICE_Systolic_MNIST_woCopy/application/main.c#L776) 可以看到上一层的输出怎样传给下一层。要追踪一次矩阵乘，先读 [mlp_nice.c 的首层分块循环](sw/NICE_Systolic_MNIST_woCopy/application/mlp_nice.c#L12)，再按板查看 NICE 指令译码和访存控制。[ATK 16×16 RTL](hw/E203_ATK_v2/E203_ATK_v2.srcs/sources_1/imports/e203/subsys/e203_subsys_nice_core.v) · [MLK 32×32 RTL](hw/E203_ATKv4_to_MLK_size32/E203_ATKv4_to_MLK_size32.srcs/sources_1/imports/e203/subsys/e203_subsys_nice_core.v)

按任务进入：[硬件工程](hw/README.md) · [固件与调试](sw/README.md) · [模型与数据](algo/README.md)。

## 工具版本

| 用途 | 版本 | 使用依据 |
|---|---|---|
| FPGA 工程 | Vivado 2020.2，Windows 64 位，Build 3064766 | 两板 XPR 指定 2020.2，历史布线报告记录构建号。 |
| 系统仿真 | ModelSim 2020.4，XSim 2020.2 | ModelSim 版本来自历史联仿配置；留存的系统级矩阵算例日志由 XSim 生成。最终 MNIST 联仿状态见下文。 |
| 固件开发 | NucleiStudio 2022.12，GNU RISC-V GCC 10.2.0，sdk-hbird_sdk 0.1.4 | 两板 ELF 使用此版 GCC 构建。SDK 配置随 [woCopy 工程](sw/NICE_Systolic_MNIST_woCopy/NICE_Systolic_MNIST_woCopy.nuproject) 提供。 |
| JTAG 调试 | OpenOCD `0.11.0+dev-02424-g787e48e66`，GNU GDB `11.0.50.20210206-git` | OpenOCD 版本取自移植日志，GDB 版本取自配套工具链。 |
| MNIST 模型 | Python 3.10.18，PyTorch 2.5.1+cu121，MQBench 0.0.6，ONNX 1.18.0，opset 17 | 算法参考环境、数据格式与各阶段入口见[模型说明](algo/mnist_v1/README.md)。 |

## 构建固件

使用 NucleiStudio 2022.12 的 GNU RISC-V GCC 10.2.0 和 Python 3.8 或更高版本。在仓库根目录运行以下命令。将 Nuclei GCC 的 bin 目录加入 PATH，或在命令末尾添加 `--toolchain <GCC的bin目录>`。

```sh
python sw/build.py ATK
python sw/build.py MLK
```

每个目标在 `sw/build/<目标>/` 下产生可下载的 `firmware.elf`、链接映射 `firmware.map`、装载映像 `firmware.bin` 和用于 testbench 的字节镜像 `firmware.mem`。脚本按项目 Debug 的 RV32IMAC、ILP32、O2、ILM 和 SDK 配置编译。链接脚本将代码装入 ITCM（0x80000000，256 KiB）；有初值的数据随 ELF 装入，启动代码复制到 DTCM（0x90000000，256 KiB）。DTCM 实现为 65,536 个 32 位字。检查 MAP 的 Memory Configuration，两区长度应各为 0x40000。[链接脚本](sw/NICE_Systolic_MNIST_woCopy/hbird_sdk/SoC/hbirdv2/Board/ddr200t/Source/GCC/gcc_hbirdv2_ilm.ld)

在 IDE 中开发时，选择 File → Import → Existing Projects into Workspace，导入 `sw/NICE_Systolic_MNIST_woCopy`。选择 Debug。MLK 采用默认 `ARRAY_SIZE=32`；ATK 在 C Compiler 的预处理宏中增加 `ARRAY_SIZE=16`，或在独立工程副本中修改 [mlp.h](sw/NICE_Systolic_MNIST_woCopy/application/mlp.h)。保持 `M_LINEAR1=32`，切换板卡后 Clean、Build。IDE 输出为 `Debug/NICE_Systolic_MNIST_woCopy.elf`。同时维护两块板时，命令行构建会将产物放进两个目录。

## 打开 FPGA 工程和上板

1. 安装 Vivado 2020.2 及目标器件支持。打开上表中与板卡对应的 XPR。设计顶层为 `system`，约束为该工程的 `*.srcs/constrs_1/new/system.xdc`。时钟、复位、UART 和 E203 JTAG 依此文件接线。MLK 的 1.8 V 调试接口经电平转换板连接 3.3 V 调试器。两板的 FPGA 管脚和 IO 电平见各自的约束文件。[ATK XDC](hw/E203_ATK_v2/E203_ATK_v2.srcs/constrs_1/new/system.xdc) · [MLK XDC](hw/E203_ATKv4_to_MLK_size32/E203_ATKv4_to_MLK_size32.srcs/constrs_1/new/system.xdc)
2. 在 IP Sources 中核对 `ip_mmcm`、`blk_mem_itcm`、`blk_mem_dtcm` 三份 XCI，执行 Generate Output Products。当前 FPGA 源码的 ITCM 使用参数化 RAM，DTCM 实例化 BRAM IP。IP 配置保留在各板工程内；程序与模型数据由 ELF 装载。
3. 执行 Run Synthesis、Run Implementation、Generate Bitstream。也可在仓库根目录使用下面的重建入口。目标名可换为 MLK。在 `*.runs/impl_1/` 查看 `system.bit` 和 `system_timing_summary_routed.rpt`。历史 ATK WNS −1.148 ns、34 个建立时间违例端点；历史 MLK 32×32 WNS +0.051 ns、TNS 0。历史 ATK 使用了增量 DCP；源码包关闭增量检查点并从 RTL 重建，布局布线及裕量可能改变。复建后应检查本次报告。
4. 在 Hardware Manager 连接 **FPGA JTAG**，选择对应 FPGA，Program Device 写入本板的 bitstream。然后连接 **E203 调试 JTAG** 和 UART。IDE 使用仓库随附的 [OpenOCD 调试配置](sw/NICE_Systolic_MNIST_woCopy/NICE_Systolic_MNIST_woCopy_debug_openocd.launch)，其脚本在 SDK 的 `Board/ddr200t/openocd_hbirdv2.cfg`。选择本板 ELF，下载到 ILM 后 Resume。硬件复位或断电后按需要重新加载。
5. 串口设置 115200、8N1。观察 `begin to inferencing MLP using nice loop`、32 行 `max idx`，随后为 `instret` 和 `cycle`。固定样本前八个类别为 **4 8 3 7 2 0 9 8**。完整结果见[模型示例](algo/mnist_v1/README.md)。

```sh
vivado -mode batch -source hw/rebuild.tcl -tclargs ATK bit
```

## Vivado 与 ModelSim 联仿

工程保留 `sim_1` 和系统顶层 `e203_tb_top`。历史配置使用 ModelSim 2020.4。先用本机 Vivado 2020.2 的 Tools → Compile Simulation Libraries 为 ModelSim 编译本工程所需的 Xilinx 器件库、unisim 和 IP 库。将 ModelSim 可执行目录加入 PATH，在 Vivado 的第三方仿真器设置中指定安装路径，并将环境变量 `MODELSIM_LIB` 设为该编译库目录。先按上文生成本板 `firmware.mem`，再在仓库根目录启动 Tcl 模式。

```sh
vivado -mode tcl -source hw/rebuild.tcl -tclargs MLK sim
```

脚本启动行为仿真，ATK 可用相同命令替换板名。在仿真 Tcl 控制台分段执行 `run 1 ms`，观察 ITCM 初始字、SDK 启动输出、类别及性能行，读完结果后停止。原 testbench 中的 `TEST_PASS` 服务于写特定测试地址的指令测试；MNIST 的观测点为 UART。默认从 Vivado 的 `*.sim/sim_1/behav/modelsim` 运行目录读包内对应板的镜像。自定义运行目录可向 vsim 传入 `+FIRMWARE=<镜像路径>`；镜像格式为字节地址从零开始的 readmemh 文本。

| 板卡与装载位置 | 当前 MNIST 镜像（相对仓库根目录） | 历史矩阵算例 |
|---|---|---|
| [ATK testbench](hw/E203_ATK_v2/E203_ATK_v2.srcs/sim_1/new/e203_tb_top.v#L274) | `sw/build/ATK/firmware.mem` | Linear_v1 |
| [MLK testbench](hw/E203_ATKv4_to_MLK_size32/E203_ATKv4_to_MLK_size32.srcs/sim_1/new/e203_tb_top.v#L274) | `sw/build/MLK/firmware.mem` | Linear_v3 |

3 月 19 日的再量化与打包仿真、3 月 22 日的全连接层仿真早于 3 月 24 日引入的五指令跨行接口。3 月 25 日的最终 MNIST 数字来自串口实测。此处提供的双板 MNIST 联仿入口待在对应 EDA 环境运行。

## 出现问题时先查哪里

| 现象 | 核对位置 |
|---|---|
| Vivado 提示缺器件、IP 或仿真库 | 查看本板 XPR 的 Part 和 IP Status，重新生成本版本 IP 产品，核查 ModelSim 库路径。 |
| FPGA 能下载，E203 调试连接失败 | 分清两条 JTAG。核对板卡 XDC 的 mcu_TCK/TMS/TDI/TDO、电平转换、主时钟和复位释放，再看 OpenOCD 控制台。 |
| 串口能启动，推理停住或分类异常 | 对照硬件 `ARRAY_SIZE` 和软件目标。确认下载的是五指令 woCopy ELF，检查 MAP 的 ITCM、DTCM 地址和固定输入。 |
| 仿真报告找不到镜像或 ITCM 为 X | 先构建同板固件，核对仿真工作目录、readmemh 文件、首地址和实际 RAM 实例；仿真器读字节镜像，板上调试器下载 ELF。 |

训练、量化、ONNX、板端参数以及历史数字的核对方法见[模型示例](algo/mnist_v1/README.md)。
