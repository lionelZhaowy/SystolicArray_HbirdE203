import os
import torch
from torchvision import datasets, transforms
import onnxruntime as ort
import time

BATCH_SIZE = 32
DATA_ROOT = os.environ.get('MNIST_DATA_ROOT', './data')
onnx_path = "onnx/MNIST_MLP.onnx"

def get_dataloader():
    test_loader = torch.utils.data.DataLoader(
        datasets.MNIST(root=DATA_ROOT, train=False, download=True,
                       transform=transforms.Compose([
                           transforms.ToTensor(),
                           transforms.Normalize((0.5,), (0.5,))
                       ])),
        batch_size=BATCH_SIZE, shuffle=False, drop_last=True) # 测试推理速度时通常不需要shuffle
    return test_loader

def measure_inference_time(session, dataloader, device_name, warmup_steps=10):
    input_name = session.get_inputs()[0].name
    
    # 获取一批数据用于预热
    images, _ = next(iter(dataloader))
    images_np = images.numpy()
    
    print(f"[{device_name}] 正在进行预热...")
    for _ in range(warmup_steps):
        session.run(None, {input_name: images_np})
        
    print(f"[{device_name}] 开始测试推理时间...")
    total_time = 0.0
    total_samples = 0
    total_batches = 0
    
    for images, _ in dataloader:
        images_np = images.numpy()
        batch_size = images_np.shape[0]
        
        # 记录推理开始时间
        start_time = time.perf_counter()
        session.run(None, {input_name: images_np})
        # 记录推理结束时间
        end_time = time.perf_counter()
        
        total_time += (end_time - start_time)
        total_samples += batch_size
        total_batches += 1

    avg_time_per_batch = total_time / total_batches
    avg_time_per_sample = total_time / total_samples

    print("-" * 40)
    print(f"[{device_name}] 测试完成 (共 {total_samples} 张图片):")
    print(f"总耗时: {total_time:.4f} 秒")
    print(f"平均每批次 ({BATCH_SIZE}张) 耗时: {avg_time_per_batch * 1000:.4f} ms")
    print(f"平均单张耗时: {avg_time_per_sample * 1000:.4f} ms")
    print("-" * 40 + "\n")

if __name__ == '__main__':
    test_loader = get_dataloader()
    
    # 检查 ONNX Runtime 可用的 Provider
    available_providers = ort.get_available_providers()
    print(f"当前系统可用的 Execution Providers: {available_providers}\n")

    # ==========================
    # 1. 纯 CPU 推理测试
    # ==========================
    if 'CPUExecutionProvider' in available_providers:
        # 指定只使用 CPU
        cpu_session = ort.InferenceSession(onnx_path, providers=['CPUExecutionProvider'])
        measure_inference_time(cpu_session, test_loader, "纯 CPU")
    else:
        print("未检测到 CPUExecutionProvider，跳过 CPU 测试。")

    # ==========================
    # 2. 纯 GPU 推理测试
    # ==========================
    if 'CUDAExecutionProvider' in available_providers:
        # 指定只使用 GPU
        gpu_session = ort.InferenceSession(onnx_path, providers=['CUDAExecutionProvider'])
        measure_inference_time(gpu_session, test_loader, "纯 GPU")
    else:
        print("未检测到 CUDAExecutionProvider，跳过 GPU 测试。请确保已安装 onnxruntime-gpu 并正确配置了 CUDA 环境。")