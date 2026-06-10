#include "insn.h"
#include <stdio.h>
//#define _DEBUG_INFO_


void normal_case(int A[ARRAY_SIZE][COL_LEN], int W[ARRAY_SIZE][COL_LEN], int Y[ARRAY_SIZE][ARRAY_SIZE]) {
	for (int i = 0; i < ARRAY_SIZE; i++) {
		for (int k = 0; k < ARRAY_SIZE; k++) {
			// 定位并提取 A 矩阵当前元素 A[i][k]
			// k / 4 找到对应的打包块，k % 4 找到在块内的字节偏移量
			int packed_a = A[i][k / 4];
			int shift_a = (3 - (k % 4)) * 8;
			int8_t a_val = (int8_t)((packed_a >> shift_a) & 0xFF);

			// 遍历 W 矩阵当前行的打包块
			for (int j_pack = 0; j_pack < COL_LEN; j_pack++) {
				int packed_w = W[k][j_pack];

				// 一次性解包 W 矩阵的 4 个连续元素 W[k][j_pack*4] ~ W[k][j_pack*4 + 3]
				int8_t w0 = (int8_t)((packed_w >> 24) & 0xFF);
				int8_t w1 = (int8_t)((packed_w >> 16) & 0xFF);
				int8_t w2 = (int8_t)((packed_w >> 8) & 0xFF);
				int8_t w3 = (int8_t)((packed_w >> 0) & 0xFF);

				// 1 个 A 元素 乘以 4 个 W 元素，累加到输出矩阵 Y 中
				Y[i][j_pack * 4 + 0] += (int32_t)a_val * w0;
				Y[i][j_pack * 4 + 1] += (int32_t)a_val * w1;
				Y[i][j_pack * 4 + 2] += (int32_t)a_val * w2;
				Y[i][j_pack * 4 + 3] += (int32_t)a_val * w3;
			}
		}
	}

#ifdef _DEBUG_INFO_
    for (int i = 0; i < ARRAY_SIZE; i++) {
        for (int j = 0; j < ARRAY_SIZE; j++) {
            printf("%d\t", Y[i][j]);
        }
        printf("\n");
    }
#endif
}

// normal test case without NICE accelerator. Y = A * W
void normal_case_orig(int8_t A[ARRAY_SIZE][ARRAY_SIZE], int8_t W[ARRAY_SIZE][ARRAY_SIZE], int32_t Y[ARRAY_SIZE][ARRAY_SIZE]) {
    for (int i = 0; i < ARRAY_SIZE; i++) {
        for (int j = 0; j < ARRAY_SIZE; j++) {
            for (int k = 0; k < ARRAY_SIZE; k++) {
                // 将 int8_t 转换为 int32_t 后再相乘，防止乘积和累加时溢出
            	Y[i][j] += (int32_t)A[i][k] * (int32_t)W[k][j];
            }
        }
    }
#ifdef _DEBUG_INFO_
	for (int i = 0; i < ARRAY_SIZE; i++) {
		for (int j = 0; j < ARRAY_SIZE; j++) {
			printf("%d\t", Y[i][j]);
		}
		printf("\n");
	}
#endif
}

// test case using NICE accelerator.
void nice_case(int A[ARRAY_SIZE][COL_LEN], int W[ARRAY_SIZE][COL_LEN], int Y[ARRAY_SIZE][ARRAY_SIZE]) {
	custom_lwbuf((int)W);
	custom_matmul((int)A);
	custom_sybuf((int)Y);

#ifdef _DEBUG_INFO_
	volatile int i, j;
	for (i = 0; i < ARRAY_SIZE; i++) {
		for (j = 0; j < ARRAY_SIZE; j++) {
			printf("%d\t", Y[i][j]);
		}
		printf("\n");
	}
#endif
}

