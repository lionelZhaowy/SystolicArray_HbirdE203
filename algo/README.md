# MNIST 算法与板端数据

两板共用五层 INT8 MLP 和同一批 32 张 MNIST 图像。按手头的输入选择起点。

| 要做的事 | 从哪里开始 | 结果用在哪里 |
|---|---|---|
| 重放固定演示 | 保留随包参数和 [固定输入](mnist_v1/inference_C/input.txt)，使用[本板固件](../sw/README.md)。 | 把串口的 32 个类别与 [output.txt](mnist_v1/inference_C/output.txt) 每行最大分数对应的类别比较。 |
| 从现有 ONNX 重做参数 | 在 mnist_v1 工作副本运行 [gen_param.py](mnist_v1/gen_param.py)，读取 onnx 根目录的伪量化图与部署图。 | 生成五份参数 TXT，用 [embed_model.py](mnist_v1/embed_model.py) 写入固件头文件和输入数组，再按板构建 ELF。 |
| 从 MNIST 重新训练 | [train.py](mnist_v1/train.py) → convert_norm.py → trainQAT.py → export_onnx.py。 | 生成自己的浮点、QAT 检查点和 ONNX，然后进入参数转换步骤。 |

文件用途、工具环境和历史检查点见 [MNIST 工程说明](mnist_v1/README.md)。

[返回项目总入口](../README.md)
