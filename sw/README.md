# E203 固件工程

| NucleiStudio 工程 | 用途 |
|---|---|
| [NICE_Systolic_MNIST_woCopy](NICE_Systolic_MNIST_woCopy/.project) | 两板最终 MNIST 演示。五层全连接网络使用跨行访存的五指令接口。 |
| [NICE_Systolic_Linear_v1](NICE_Systolic_Linear_v1/application/main.c) | 早期矩阵算例，追溯原始 ATK testbench 的程序。 |
| [NICE_Systolic_Linear_v3](NICE_Systolic_Linear_v3/application/main.c) | 早期矩阵算例，原始 MLK32 testbench 曾指向此工程；留存程序配置为 16×16。 |

## 构建与装载

在 NucleiStudio 2022.12 用 Existing Projects into Workspace 导入 woCopy 目录，选择 Debug。按 [mlp.h](NICE_Systolic_MNIST_woCopy/application/mlp.h) 配置阵列尺寸：ATK 为 16，MLK 为 32，批量 `M_LINEAR1` 均为 32。切换板卡后执行 Clean、Build。IDE 输出 `Debug/NICE_Systolic_MNIST_woCopy.elf`。先用 FPGA JTAG 写本板位流，再用 E203 JTAG 加载 ELF 到 ILM 并 Resume。

命令行构建使用 Nuclei GCC 10.2.0。从仓库根目录运行 `python sw/build.py ATK` 或 `python sw/build.py MLK`，脚本为本板设置阵列尺寸并输出到 `sw/build/<板名>/`。[构建脚本](build.py)

| 文件 | 谁使用、查什么 |
|---|---|
| firmware.elf | E203 调试器下载程序及初始数据。 |
| firmware.map | 检查 ITCM（0x80000000）和 DTCM（0x90000000）各占 256 KiB 地址空间，再查各段和权重符号。 |
| firmware.bin | 连续的固件装载映像，用于核对装载字节。 |
| firmware.mem | 系统 TB 用 readmemh 装入 ITCM 的字节镜像。 |

## 从串口结果追到指令

从 [main.c](NICE_Systolic_MNIST_woCopy/application/main.c) 的五个 linear 调用看各层输入与输出，再读 [mlp_nice.c](NICE_Systolic_MNIST_woCopy/application/mlp_nice.c) 的分块循环和 [insn.h](NICE_Systolic_MNIST_woCopy/application/insn.h) 的自定义指令封装。运行固定批次后，115200、8N1 串口应输出 32 个 `max idx` 以及指令、周期计数。用[算法目录](../algo/README.md)的参考分数核对类别；要查硬件译码或仿真镜像，转到[板级工程](../hw/README.md)。

[返回项目总入口](../README.md)
