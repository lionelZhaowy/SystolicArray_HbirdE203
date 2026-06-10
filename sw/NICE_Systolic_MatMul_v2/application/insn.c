#include "insn.h"
#include <stdio.h>
//#define _DEBUG_INFO_


void normal_case(int A[MATRIX_M][PACK_OF_COL_A], int W[MATRIX_N][PACK_OF_COL_W], int Y[MATRIX_M][MATRIX_K]) {
	// 1. 遍历 A 矩阵的行 (M 维度)
	for (int i = 0; i < MATRIX_M; i++) {

		// 2. 遍历 A 矩阵的列 / W 矩阵的行 (N 维度)
		for (int k = 0; k < MATRIX_N; k++) {

			// 定位并提取 A 矩阵当前元素 A[i][k]
			// k / 4 找到对应的打包块，k % 4 找到在块内的字节偏移量 (大端对齐)
			int packed_a = A[i][k / 4];
			int shift_a = (3 - (k % 4)) * 8;
			int8_t a_val = (int8_t)((packed_a >> shift_a) & 0xFF);

			// 3. 遍历 W 矩阵的列 (K 维度，以 Pack 为单位步进)
			for (int j_pack = 0; j_pack < PACK_OF_COL_W; j_pack++) {
				int packed_w = W[k][j_pack];

				// 一次性解包 W 矩阵的 4 个连续元素 W[k][j_pack*4] ~ W[k][j_pack*4 + 3]
				int8_t w0 = (int8_t)((packed_w >> 24) & 0xFF);
				int8_t w1 = (int8_t)((packed_w >> 16) & 0xFF);
				int8_t w2 = (int8_t)((packed_w >> 8)  & 0xFF);
				int8_t w3 = (int8_t)((packed_w >> 0)  & 0xFF);

				// 1 个 A 元素 乘以 4 个 W 元素，累加到输出矩阵 Y 中
				int j_base = j_pack * 4;
				if (j_base + 0 < MATRIX_K) Y[i][j_base + 0] += (int32_t)a_val * w0;
				if (j_base + 1 < MATRIX_K) Y[i][j_base + 1] += (int32_t)a_val * w1;
				if (j_base + 2 < MATRIX_K) Y[i][j_base + 2] += (int32_t)a_val * w2;
				if (j_base + 3 < MATRIX_K) Y[i][j_base + 3] += (int32_t)a_val * w3;
			}
		}
	}

#ifdef _DEBUG_INFO_
	for (int m = 0; m < MATRIX_M; m++) {
		for (int k = 0; k < MATRIX_K; k++) {
			printf("%d\t", Y[m][k]);
		}
		printf("\n");
	}
#endif
}

// normal test case without NICE accelerator. Y = A * W
void normal_case_orig(int8_t A[MATRIX_M][MATRIX_N], int8_t W[MATRIX_N][MATRIX_K], int32_t Y[MATRIX_M][MATRIX_K]) {
    for (int m = 0; m < MATRIX_M; m++) {
        for (int k = 0; k < MATRIX_K; k++) {
            for (int n = 0; n < MATRIX_N; n++) {
                // 将 int8_t 转换为 int32_t 后再相乘，防止乘积和累加时溢出
            	Y[m][k] += (int32_t)A[m][n] * (int32_t)W[n][k];
            }
        }
    }
#ifdef _DEBUG_INFO_
	for (int m = 0; m < MATRIX_M; m++) {
		for (int k = 0; k < MATRIX_K; k++) {
			printf("%d\t", Y[m][k]);
		}
		printf("\n");
	}
#endif
}

// normal test case without NICE accelerator. Y = A * W
void normal_case_orig_tiled(int8_t A[MATRIX_M][MATRIX_N], int8_t W[MATRIX_N][MATRIX_K], int32_t Y[MATRIX_M][MATRIX_K]) {
	for (int m_blk = 0; m_blk < MATRIX_M; m_blk += ARRAY_SIZE) {
		for (int k_blk = 0; k_blk < MATRIX_K; k_blk += ARRAY_SIZE) {
			for (int n_blk = 0; n_blk < MATRIX_N; n_blk += ARRAY_SIZE) {
				// 计算当前块的有效边界，防止在最后几个不完整的块中越界
				int m_end = MIN(m_blk + ARRAY_SIZE, MATRIX_M);
				int k_end = MIN(k_blk + ARRAY_SIZE, MATRIX_K);
				int n_end = MIN(n_blk + ARRAY_SIZE, MATRIX_N);

				for (int m = m_blk; m < m_end; m++) {
					for (int k = k_blk; k < k_end; k++) {
						for (int n = n_blk; n < n_end; n++) {
							Y[m][k] += (int32_t)A[m][n] * (int32_t)W[n][k];
						}
					}
				}
			}
		}
	}
#ifdef _DEBUG_INFO_
	for (int m = 0; m < MATRIX_M; m++) {
		for (int k = 0; k < MATRIX_K; k++) {
			printf("%d\t", Y[m][k]);
		}
		printf("\n");
	}
#endif
}

// test case using NICE accelerator.
void nice_case(int A[MATRIX_M][PACK_OF_COL_A], int W[MATRIX_N][PACK_OF_COL_W], int Y[MATRIX_M][MATRIX_K]) {
	// 分配局部缓冲区，输入使用 Pack 维度，输出使用正常维度
	volatile int A_buf[ARRAY_SIZE][PACK_PER_ARRAY];
	volatile int W_buf[ARRAY_SIZE][PACK_PER_ARRAY];
	volatile int Y_buf[ARRAY_SIZE][ARRAY_SIZE];
	volatile int B_buf[ARRAY_SIZE];

	for (int i = 0; i < ARRAY_SIZE; i++) {
		B_buf[i] = 0;
	}

	// 1. 遍历 Y 矩阵的 M 维度块
	for (int m_blk = 0; m_blk < MATRIX_M; m_blk += ARRAY_SIZE) {
		// 2. 遍历 Y 矩阵的 K 维度块
		for (int k_blk = 0; k_blk < MATRIX_K; k_blk += ARRAY_SIZE) {

			custom_lybuf((int)B_buf);
			// 3. 遍历 N 维度块进行累加
			for (int n_blk = 0; n_blk < MATRIX_N; n_blk += ARRAY_SIZE) {

				// --- 处理 W 矩阵块并送入阵列 (读取 Pack 格式) ---
				for (int i = 0; i < ARRAY_SIZE; i++) {
					for (int j = 0; j < PACK_PER_ARRAY; j++) {
						int r = n_blk + i;
						int c_pack = (k_blk / DIN_PER_PACK) + j;
						if (r < MATRIX_N && c_pack < PACK_OF_COL_W) {
							W_buf[i][j] = W[r][c_pack];
						} else {
							W_buf[i][j] = 0;
						}
					}
				}
				custom_lwbuf((int)W_buf);

				// --- 处理 A 矩阵块并送入阵列 (读取 Pack 格式) ---
				for (int i = 0; i < ARRAY_SIZE; i++) {
					for (int j = 0; j < PACK_PER_ARRAY; j++) {
						int r = m_blk + i;
						int c_pack = (n_blk / DIN_PER_PACK) + j;
						if (r < MATRIX_M && c_pack < PACK_OF_COL_A) {
							A_buf[i][j] = A[r][c_pack];
						} else {
							A_buf[i][j] = 0; // 越界部分补 0
						}
					}
				}
				custom_matmul((int)A_buf); // 加载打包好的输入并触发硬件解包、计算、累加
			}

			// 4. 获取 16x16 的 Y 累加结果
			custom_sybuf((int)Y_buf);

			// 5. 将硬件取回的解包结果写回到主存 Y 矩阵中
			for (int i = 0; i < ARRAY_SIZE; i++) {
				for (int j = 0; j < ARRAY_SIZE; j++) {
					if (m_blk + i < MATRIX_M && k_blk + j < MATRIX_K) {
						Y[m_blk + i][k_blk + j] = Y_buf[i][j];
					}
				}
			}

		}
	}

#ifdef _DEBUG_INFO_
	for (int m = 0; m < MATRIX_M; m++) {
		for (int k = 0; k < MATRIX_K; k++) {
			printf("%d\t", Y[m][k]);
		}
		printf("\n");
	}
#endif
}

