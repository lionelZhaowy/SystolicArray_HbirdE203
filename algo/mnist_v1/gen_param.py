import os
import numpy as np
import onnx
from onnx.numpy_helper import to_array

from utee.quant_utils import PyGraph, pure_quantize, compute_mul_shift

def parse_args():
    import argparse
    parser = argparse.ArgumentParser(description="Model Quantization")
    parser.add_argument("--log_dir", default=None, type=str)
    parser.add_argument("--model_dir", default='onnx', type=str)
    parser.add_argument("--model_prefix", default='MNIST_MLP', type=str)
    parser.add_argument("--export_dir", default='inference_C', type=str)
    parser.add_argument("--bit_width", default=8, type=int)
    parser.add_argument("--bias_bit_width", default=32, type=int)
    args = parser.parse_args()
    return args

def main(args):
    ox_model = onnx.shape_inference.infer_shapes(onnx.load(os.path.join(args.model_dir, args.model_prefix + '_deploy_model.onnx')))
    ox_model_fake = onnx.shape_inference.infer_shapes(onnx.load(os.path.join(args.model_dir, args.model_prefix + '.onnx')))
    graph = PyGraph(ox_model)
    graph_fake = PyGraph(ox_model_fake)
    quant_op_type = ['Gemm']

    for layer_idx, (node_name, op_node) in enumerate(graph.op.items()):
        if op_node.op_type in ['Gemm']:
            op_act = graph.op_act(op_node)  # hardcoded with relu.
            print("Node {} with activation: {}".format(node_name, op_act))

            # find DequantizeLinear node connected to input/weight/output
            input_node_name = graph_fake.find_next_quantize_op(quant_op_type, op_node.input[0])
            weight_node_name = graph_fake.find_next_quantize_op(quant_op_type, op_node.input[1])
            quant_act_name = graph_fake.find_next_quantize_op(quant_op_type, op_node.output[0])

            # get scale from DequantizeLinear node
            s_input  = to_array(graph_fake.weight[graph_fake.op[input_node_name].input[1]])
            s_weight  = to_array(graph_fake.weight[graph_fake.op[weight_node_name].input[1]])
            s_output = to_array(graph_fake.weight[graph_fake.op[quant_act_name].input[1]])
            s = [1/s_input, 1/s_weight, 1/s_output]

            mul, shift = compute_mul_shift(float(s[0]), float(s[1]), float(s[2]))

            # convert quantized weights
            weight = to_array(graph.weight.get(op_node.input[1]))
            quant_weight = pure_quantize(weight, s[1], args.bit_width)

            if len(op_node.input) == 3:
                bias = to_array(graph.weight.get(op_node.input[2]))
                quant_bias = pure_quantize(bias, float(s[0] * s[1]), args.bias_bit_width).astype(np.float32)

            # export quantization parameters and quantized weights
            # 1. 权重转置
            weight_t = quant_weight.T

            # 提取转置后的维度信息
            N_dim = weight_t.shape[0]  # C语言中的行数 (N_LINEAR1)
            K_dim = weight_t.shape[1]  # 转置后的列数，用于后续打包 (K_LINEAR1)

            # 2. 处理权重 W (INT8 -> 打包为 INT32 大端序)
            packed_weights = []
            for i in range(N_dim):
                row_packed = []
                # 沿着 K_dim 步长为4进行打包
                for j in range(0, K_dim, 4):
                    # 提取转置后矩阵的元素，并使用 & 0xFF 截断为8位，防止负数补码破坏高位
                    w0 = int(weight_t[i, j]) & 0xFF   if j < K_dim else 0
                    w1 = int(weight_t[i, j+1]) & 0xFF if j+1 < K_dim else 0
                    w2 = int(weight_t[i, j+2]) & 0xFF if j+2 < K_dim else 0
                    w3 = int(weight_t[i, j+3]) & 0xFF if j+3 < K_dim else 0
                    
                    # 大端序拼接：w0在最高字节，w3在最低字节
                    packed_val = (w0 << 24) | (w1 << 16) | (w2 << 8) | w3
                    row_packed.append(f"0x{packed_val:08x}")
                    
                packed_weights.append(row_packed)

            # 3. 导出至 C 语言文件
            export_param_path = os.path.join(args.export_dir, f"params{layer_idx}.txt")
            os.makedirs(os.path.dirname(export_param_path), exist_ok=True)

            with open(export_param_path, 'w') as f:
                # --- 写入乘子 (Mul) 和移位数 (Shift) ---
                f.write(f"// Layer {layer_idx} Parameters\n")
                f.write(f"int M_{layer_idx} = {int(mul)};\n")
                f.write(f"int N_{layer_idx} = {int(shift)};\n\n")
                
                # --- 写入权重 W ---
                pack_of_k = len(packed_weights[0])
                f.write(f"int W_{layer_idx}[{N_dim}][{pack_of_k}] = {{\n")
                for row in packed_weights:
                    f.write("\t\t{\n")
                    # 继续保持每 8 个打包数据(32个原始INT8权重)换行，方便查看和对齐
                    for k in range(0, len(row), 8):
                        chunk = row[k:k+8]
                        line_str = ", ".join(chunk)

                        if k + 8 < len(row):
                            f.write(f"\t\t\t{line_str},\n")
                        else:
                            f.write(f"\t\t\t{line_str}\n")
                    f.write("\t\t},\n")
                f.write("};\n\n")
                
                # --- 写入偏置 B ---
                # 将偏置显式转换为 int，防止带有小数点的 float 格式破坏 C 语言编译
                f.write(f"int B_{layer_idx}[{len(quant_bias)}] = {{\n")
                
                bias_int_list = [str(int(b)) for b in quant_bias]
                
                # 偏置采用每 8 个数据换一行
                for k in range(0, len(bias_int_list), 8):
                    chunk = bias_int_list[k:k+8]
                    line_str = ", ".join(chunk)
                    if k + 8 < len(bias_int_list):
                        f.write(f"\t\t{line_str},\n")
                    else:
                        f.write(f"\t\t{line_str}\n")
                f.write("};\n")

        else:
            print("Node {} ".format(node_name))


if __name__ == "__main__":
    args = parse_args()
    main(args)
