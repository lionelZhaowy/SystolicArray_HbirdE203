import numpy as np
import os

# --- 配置参数 ---
MATRIX_M = 24
MATRIX_N = 9
MATRIX_K = 35

# 设置生成文件和读取文件的目标路径 (Vivado 仿真导入路径)
sim_path = "./E203_ATK_v4.srcs/sim_1/data"


def to_hex_str(val, bits):
    """将带符号整数转换为指定位宽的十六进制字符串。"""
    mask = (1 << bits) - 1
    return f"{(int(val) & mask):0{bits//4}x}"


def generate_test_vectors():
    print("生成测试数据 (Y = A x W)...")

    # 确保目标路径存在，如果不存在则自动创建
    os.makedirs(sim_path, exist_ok=True)

    # 生成 -128 到 127 之间的随机 INT8 矩阵
    # A: 激活矩阵 (Activation)  shape: (MATRIX_M, MATRIX_N)
    # W: 权重矩阵 (Weight)      shape: (MATRIX_N, MATRIX_K)
    A = np.random.randint(-2**7, 2**7-1, size=(MATRIX_M, MATRIX_N), dtype=np.int8)
    W = np.random.randint(-2**7, 2**7-1, size=(MATRIX_N, MATRIX_K), dtype=np.int8)
    # B = np.random.randint(-2**23, 2**23-1, size=(MATRIX_K), dtype=np.int32)
    B = np.random.randint(-2**8, 2**8-1, size=(MATRIX_K), dtype=np.int32)

    # 理论计算 (使用 int32 防止溢出)
    # 约定: Y = A x W, shape: (MATRIX_M, MATRIX_K)
    Y_theory_AxW = np.dot(A.astype(np.int32), W.astype(np.int32))
    Y_theory_AxW_addB = Y_theory_AxW + B

    # 定义文件路径
    file_a = os.path.join(sim_path, "matrix_a.hex")
    file_w = os.path.join(sim_path, "matrix_w.hex")
    file_b = os.path.join(sim_path, "matrix_b.hex")
    file_Y_theory_AxW_addB = os.path.join(sim_path, "Y_theory_AxW_addB.npy")

    # 写入矩阵 A：逐行写入，每行 MATRIX_N 个 int8
    with open(file_a, "w") as f:
        for r in range(MATRIX_M):
            row_hex = "".join([to_hex_str(A[r, c], 8) for c in range(MATRIX_N)])
            f.write(row_hex + "\n")

    # 写入矩阵 W：逐行写入，每行 MATRIX_K 个 int8
    with open(file_w, "w") as f:
        for r in range(MATRIX_N):
            row_hex = "".join([to_hex_str(W[r, c], 8) for c in range(MATRIX_K)])
            f.write(row_hex + "\n")
    
    with open(file_b, "w") as f:
        for k in range(MATRIX_K):
            row_hex = "".join([to_hex_str(B[k], 32)])
            f.write(row_hex + "\n")

    # 保存理论值供后续比对
    np.save(file_Y_theory_AxW_addB, Y_theory_AxW_addB)

    # 定义文件路径 (可读性更好的 txt 版本)
    file_a_txt = os.path.join(sim_path, "matrix_a.txt")
    file_w_txt = os.path.join(sim_path, "matrix_w.txt")
    file_b_txt = os.path.join(sim_path, "matrix_b.txt")
    file_y_axw_txt_addB_txt = os.path.join(sim_path, "Y_theory_AxW_addB.txt")

    with open(file_a_txt, "w") as f:
        # 先写十进制
        for r in range(MATRIX_M):
            row = "".join([str(int(A[r, c])) + ", " for c in range(MATRIX_N)])
            row = "{" + row[:-2] + "},"
            f.write(row + "\n")

        f.write("\n")
        for r in range(MATRIX_M):
            row_hex = "{0x"
            for idx,c in enumerate(range(MATRIX_N)):
                if idx % 4 == 0 and idx != 0:
                    row_hex += " ,0x"
                row_hex += to_hex_str(A[r, c], 8) 
            f.write(row_hex + "}," + "\n")

    with open(file_w_txt, "w") as f:
        # 先写十进制
        for r in range(MATRIX_N):
            row = "".join([str(int(W[r, c])) + ", " for c in range(MATRIX_K)])
            row = "{" + row[:-2] + "},"
            f.write(row + "\n")

        f.write("\n")
        for r in range(MATRIX_N):
            row_hex = "{0x"
            for idx,c in enumerate(range(MATRIX_K)):
                if idx % 4 == 0 and idx != 0:
                    row_hex += " ,0x"
                row_hex += to_hex_str(W[r, c], 8)
            f.write(row_hex + "}," + "\n")

    with open(file_b_txt, "w") as f:
        # 先写十进制
        for k in range(MATRIX_K):
            row = str(int(B[k])) + ", "
            f.write(row + "\n")

        f.write("\n")
        for k in range(MATRIX_K):
            row_hex = to_hex_str(B[k], 32)
            f.write("0x" + row_hex + ", ")
            if k % 4 == 3:
                f.write("\n")

    with open(file_y_axw_txt_addB_txt, "w") as f:
        for r in range(MATRIX_M):
            row = "".join([str(int(Y_theory_AxW_addB[r, c])) + ", " for c in range(MATRIX_K)])
            row = "{" + row[:-2] + "},"
            f.write(row + "\n")

    print(f"   成功生成文件，已保存至: {sim_path}")
    print(f"   A shape={A.shape}, W shape={W.shape}, Y shape={Y_theory_AxW_addB.shape}")


if __name__ == "__main__":
    generate_test_vectors()
