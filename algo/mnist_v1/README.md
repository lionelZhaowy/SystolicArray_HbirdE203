# MNIST 模型与板端输入

五层 MLP 的维度为 784 → 64 → 64 → 32 → 16 → 10。前四层启用 ReLU。数据按 4 个 INT8 组成 1 个 32 位字，先出现的元素放高字节，末层 10 列按组补齐。板上顺序、填充和输出类别由配套 C 工程定义。

## 模型目录中的文件

| 目录 | 从这里取什么 |
|---|---|
| [log/MLP_v1.1](log/MLP_v1.1) | 历史浮点检查点 best-185.pth，供归一化转换。 |
| [log/MLP_v1.1_QAT](log/MLP_v1.1_QAT) | 历史 QAT 检查点 best-105.pth，供 ONNX 导出。 |
| [onnx](onnx) | 根目录的 MNIST_MLP.onnx 提供伪量化节点，MNIST_MLP_deploy_model.onnx 提供部署权重；生成整数参数时两者配套使用。 |
| [inference_C](inference_C) | params1/3/5/7/9.txt 对应固件第 1–5 层。input.txt 保存打包像素，output.txt 保存主机对照分数。 |
| [mqbench](mqbench) | trainQAT.py 使用的训练端量化实现。 |
| [mqbench_export](mqbench_export) | export_onnx.py 使用的导出端实现。 |

## 复现顺序

从本目录运行下列命令。Linux 参考环境为 Python 3.10.18、PyTorch 2.5.1+cu121、torchvision 0.20.1+cu121、NumPy 1.26.4、ONNX 1.18.0、onnxsim 0.4.36、TensorBoard 2.19.0，另需 tqdm、OpenCV 和 ONNX Runtime。本地参考环境同时记录 CPU 和 GPU 版 ONNX Runtime，CPU 参考包为 1.22.2。训练和导出脚本使用 CUDA；读取已保存 ONNX 转换权重可用 CPU。训练使用随项目的 mqbench，导出使用 mqbench_export（均标为 0.0.6）。ONNX 元数据记录 opset 17。以上为现有环境与文件记录，完整环境从零安装仍待验证。

| 步骤 | 输入与入口 | 输出与下游 |
|---|---|---|
| ① 浮点训练 | `python train.py --logdir ./log/MLP_v1.1`。torchvision 首次运行下载 MNIST，`MNIST_DATA_ROOT` 默认指向本目录的 data；浮点脚本在其中再使用 mnist-data 子目录。归一化均值 0.1307、标准差 0.3081。 | checkpoints 写入指定目录；历史选用 `best-185.pth`。每次独立训练的最佳轮次可能不同，应使用实际选中的权重。 |
| ② 归一化转换 | `python convert_norm.py` 读取历史 `log/MLP_v1.1/best-185.pth`，按脚本变换第一层并用均值、标准差各 0.5 的数据评估。 | `best-185-new.pth` 供 QAT 初始化。新一轮浮点训练若选中其他轮次，先对应调整输入文件。 |
| ③ 量化感知训练 | `python trainQAT.py`。读取转换后的权重和 MNIST，以 TensorRT 后端配置做校准和 INT8 QAT。 | `log/MLP_v1.1_QAT/` 内生成校准与最佳权重。历史导出点为 `best-105.pth`。 |
| ④ 导出 | `python export_onnx.py` 读取 QAT 权重，传入 32×1×28×28 输入形状。 | 根层 `onnx/MNIST_MLP.onnx` 保留伪量化节点，`onnx/MNIST_MLP_deploy_model.onnx` 提供部署权重，同时保存 clip ranges。 |
| ⑤ 生成整数参数 | `python gen_param.py --export_dir inference_C` 同时读取上述两张图，依 Gemm 层取量化尺度、转置权重、打包并计算偏置、乘子和移位。 | `params1/3/5/7/9.txt` 对应固件中的层 1 至 5。 |
| ⑥ 选择测试批次 | 历史复现直接使用 `inference_C/input.txt` 和 `output.txt`。需要新样本时才运行 `python gen_inout.py`；它从测试集随机抽 32 张，调用伪量化图，覆盖这两个文件。 | input 保存打包像素和标签；output 保存同一批次的每类分数。 |
| ⑦ 写入 C 工程 | 运行下列嵌入命令，读取第五、六步的文件。 | 生成 `mlp_param.h` 和 `mnist_input.inc`。随后从仓库根目录按板构建 ELF。 |

```sh
python embed_model.py --output ../../sw/NICE_Systolic_MNIST_woCopy/application
```

[嵌入脚本](embed_model.py) 将 ONNX 节点 1、3、5、7、9 依次映射到固件第 1–5 层。例如 `params3.txt` 中的 `W_3/B_3/M_3/N_3` 在固件第 2 层对应 `W_2/B_2/M_2/N_2`，分别保存打包权重、偏置、乘子和移位。生成结果见 [mlp_param.h](../../sw/NICE_Systolic_MNIST_woCopy/application/mlp_param.h)。

脚本只从 [input.txt](inference_C/input.txt) 提取 `input_img` 数组，把 32 张图的 6,272 个打包字写入 [mnist_input.inc](../../sw/NICE_Systolic_MNIST_woCopy/application/mnist_input.inc)，由 [main.c](../../sw/NICE_Systolic_MNIST_woCopy/application/main.c#L709) 引入。[output.txt](inference_C/output.txt) 留在主机上，按行取十个分数中首个最大值的索引（0–9），与同序串口输出的 `max idx` 比较。

开源树保留历史浮点和 QAT 两个选中检查点、两份 ONNX、已打包的参数与固定测试批次，可以从相应步骤开始。重做训练或随机选择批次时使用独立工作副本，便于与历史输入比对。

## 判断结果

固定样本的 32 个预期类别依次是：

```text
4 8 3 7 2 0 9 8 2 9 6 3 1 2 2 1 7 5 9 8 3 7 0 3 2 4 7 1 1 9 0 8
```

3 月 25 日的历史串口截图显示，16×16 批推理为 81,166 周期、3,494 条指令，32×32 为 37,577 周期、600 条指令。组会报告按 KU060、50 MHz 分析性能；其中 32×32 对应 MLK。类别可对照各行 max idx，量化分数允许出现取整差异，例如第一张板端最高分 40、伪量化参考 41，两者均判为 4。当前 main 启用 NICE 计数，历史截图还打印标量对照。97.30% / 97.26% 是项目报告的整测试集浮点 / QAT 准确率，32 张固定样本另作演示。

本次已从保存的 ONNX 用 CPU 重建参数，五个文件与历史导出逐字节一致。训练、ONNX 重新导出和最终固件上板均保留原验证状态。
