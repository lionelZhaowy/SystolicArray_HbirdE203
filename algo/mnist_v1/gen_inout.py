import os
import torch
from torchvision import datasets, transforms
import numpy as np
import onnx
import onnxruntime

from utee.quant_utils import pure_quantize

def to_numpy(tensor):
        return tensor.detach().cpu().numpy() if tensor.requires_grad else tensor.cpu().numpy()

BATCH_SIZE = 32
DATA_ROOT = os.environ.get('MNIST_DATA_ROOT', './data')

test_loader = torch.utils.data.DataLoader(
            datasets.MNIST(root=DATA_ROOT, train=False, download=True,
                           transform=transforms.Compose([
                                transforms.ToTensor(),
                                transforms.Normalize((0.5,), (0.5,))
                            ])),
            batch_size=BATCH_SIZE, shuffle=True)

onnx_path = "onnx/MNIST_MLP.onnx"
export_path_i = "inference_C/input.txt"
export_path_o = "inference_C/output.txt"

# 确保输出路径文件夹存在
os.makedirs(os.path.dirname(export_path_i), exist_ok=True)
os.makedirs(os.path.dirname(export_path_o), exist_ok=True)

net = onnxruntime.InferenceSession(onnx_path, providers=['CUDAExecutionProvider', 'CPUExecutionProvider'])

scale_out = None
graph = onnx.load(onnx_path).graph
scale_tensor_name = graph.node[-1].input[1]
for initializer in graph.initializer:
    if initializer.name == scale_tensor_name:
        scale_out = onnx.numpy_helper.to_array(initializer).item()
        break

# 1. 随机选取一个batch的数据
images, labels = next(iter(test_loader))

images_onnx = {net.get_inputs()[0].name: to_numpy(images)}
outputs = net.run(None, images_onnx)[0]

outputs_int8 = pure_quantize(outputs, 1/scale_out, 8)
outputs_int8 = outputs_int8.astype(np.int8)

with open(export_path_o, 'w') as f:
    for i in range(BATCH_SIZE):
        f.write(f"\t{outputs_int8[i]},\n")


# 2. 将数据展平，并逆向转换为INT8格式
# 此时 images 形状为 [16, 1, 28, 28]，内部值为 [-1, 1] 之间的浮点数
# 展平为 [BATCH_SIZE, 784]
images = images.view(BATCH_SIZE, -1)

# 将范围从 [-1, 1] 还原回 [0, 1]，然后映射到 [0, 255] 并四舍五入得到 UINT8 原值
images_uint8 = torch.round((images * 0.5 + 0.5) * 255).to(torch.int32)

# 减去 128 转换为 INT8 格式 [-128, 127]
images_int8 = images_uint8 - 128

# 3. 按大端序每4个8位像素打包为1个32位数据
packed_batch = []
for i in range(BATCH_SIZE):
    row_packed = []
    # 每行784个像素，步长为4
    for j in range(0, images_int8.shape[1], 4):
        # 提取4个连续像素，使用 & 0xFF 截断为8位，防止Python处理负数时产生多余的高位全1
        p0 = images_int8[i, j].item() & 0xFF
        p1 = images_int8[i, j+1].item() & 0xFF
        p2 = images_int8[i, j+2].item() & 0xFF
        p3 = images_int8[i, j+3].item() & 0xFF
        
        # 大端序打包：p0在最高字节，p3在最低字节
        packed_val = (p0 << 24) | (p1 << 16) | (p2 << 8) | p3
        
        # 格式化为16进制，如 0x0c65f3be
        row_packed.append(f"0x{packed_val:08x}")

    packed_batch.append(row_packed)

# 4. 导出为C语言支持的头文件格式
with open(export_path_i, 'w') as f:
    f.write("int input_img[M_LINEAR1][PACK_OF_N_LINEAR1] = {\n")
    for row in packed_batch:
        f.write("\t\t{\n")
        # 将打包好的196个数据，按每7个（即28个像素，刚好是原图的1行）进行分割换行
        for k in range(0, len(row), 7):
            chunk = row[k:k+7]
            # 用逗号连接这7个数据
            line_str = ", ".join(chunk)
            
            # 判断是否是该图的最后一行，如果不是，则在末尾加逗号
            if k + 7 < len(row):
                f.write(f"\t\t\t{line_str},\n")
            else:
                f.write(f"\t\t\t{line_str}\n")
                
        f.write("\t\t},\n")
    f.write("};\n")
    label_values = ", ".join(str(label) for label in labels.tolist())
    f.write("int input_label[M_LINEAR1] = {" + label_values + "};\n")

print(f"成功将打包好的数据导出至: {export_path_i}")
print(f"其中 M_LINEAR1 (行数) = {BATCH_SIZE}")
print(f"其中 PACK_OF_N_LINEAR1 (列数) = {len(packed_batch[0])}")