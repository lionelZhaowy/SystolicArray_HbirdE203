#include "insn.h"
#include <stdio.h>
//#define _DEBUG_INFO_

#include <stdint.h>
#include <stdio.h>


void normal_case(int A[PAD_M][PACK_OF_COL_A], int W[PAD_N][PACK_OF_COL_W], int B[PAD_K], int Y[PAD_M][PACK_OF_COL_W], int M_mult, int N_shift, int ReLU_en) {

    // 1. 行遍历：使用补零对齐后的 PAD_M
    for (int i = 0; i < PAD_M; i++) {

        // 2. 累加器扩展为 PAD_K 大小
        int32_t acc[PAD_K];
        for (int k = 0; k < PAD_K; k++) {
            acc[k] = B[k];
        }

        // 3. 列/通道遍历：使用补零对齐后的 PAD_N
        for (int k = 0; k < PAD_N; k++) {
            int packed_a = A[i][k / DIN_PER_PACK];
            int shift_a = (3 - (k % DIN_PER_PACK)) * 8;
            int8_t a_val = (int8_t)((packed_a >> shift_a) & 0xFF);

            // 此时 PACK_OF_COL_W 是基于 PAD_K 计算的，必定是完整的包
            for (int j_pack = 0; j_pack < PACK_OF_COL_W; j_pack++) {
                int packed_w = W[k][j_pack];

                int8_t w0 = (int8_t)((packed_w >> 24) & 0xFF);
                int8_t w1 = (int8_t)((packed_w >> 16) & 0xFF);
                int8_t w2 = (int8_t)((packed_w >> 8)  & 0xFF);
                int8_t w3 = (int8_t)((packed_w >> 0)  & 0xFF);

                int j_base = j_pack * DIN_PER_PACK;

                // 4. 【优化】移除边界判断！因为 PAD_K 肯定是 4 的倍数，绝对不会越界
                acc[j_base + 0] += (int32_t)a_val * w0;
                acc[j_base + 1] += (int32_t)a_val * w1;
                acc[j_base + 2] += (int32_t)a_val * w2;
                acc[j_base + 3] += (int32_t)a_val * w3;
            }
        }

        // 5. 量化与打包阶段
        for (int j_pack = 0; j_pack < PACK_OF_COL_W; j_pack++) {
            int32_t packed_y = 0;

            for (int byte_idx = 0; byte_idx < DIN_PER_PACK; byte_idx++) {
                int j = j_pack * DIN_PER_PACK + byte_idx;
                int32_t q_val = 0;

                // 【优化】同样移除 if (j < MATRIX_K) 判断
                int64_t temp = (int64_t)acc[j] * M_mult;
                q_val = (int32_t)(temp >> N_shift);

                if (ReLU_en && q_val < 0) {
                    q_val = 0;
                }

                if (q_val > 127) q_val = 127;
                if (q_val < -128) q_val = -128;

                uint8_t out_8 = (uint8_t)(q_val & 0xFF);
                int shift_y = (3 - byte_idx) * 8;
                packed_y |= ((uint32_t)out_8 << shift_y);
            }

            Y[i][j_pack] = packed_y;
        }
    }

#ifdef _DEBUG_INFO_
    // 打印时，仅打印有效原始矩阵部分 (MATRIX_M 和 MATRIX_K)
    for (int m = 0; m < MATRIX_M; m++) {
        for (int k = 0; k < MATRIX_K; k++) {
            int packed_y = Y[m][k / DIN_PER_PACK];
            int shift = (3 - (k % DIN_PER_PACK)) * 8;
            int8_t val = (int8_t)((packed_y >> shift) & 0xFF);
            printf("%d\t", val);
        }
        printf("\n");
    }
#endif
}


// test case using NICE accelerator.
void nice_case(int A[PAD_M][PACK_OF_COL_A], int W[PAD_N][PACK_OF_COL_W], int B[PAD_K], int Y[PAD_M][PACK_OF_COL_W], int M_mult, int N_shift, int ReLU_en) {

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N_shift & 0x1F) << 16) | (M_mult & 0xFFFF);
    custom_sparam(config);

    // --- 注意：这里循环边界全部改为 PAD_M, PAD_K, PAD_N ---
    for (int m_blk = 0; m_blk < PAD_M; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < PAD_K; k_blk += ARRAY_SIZE) {

            int b_block_addr = (int)&B[k_blk];
            custom_lybuf(b_block_addr);

            for (int n_blk = 0; n_blk < PAD_N; n_blk += ARRAY_SIZE) {
                int w_block_addr = (int)&W[n_blk][k_blk / DIN_PER_PACK];
                int w_stride_len = PACK_OF_COL_W;
                custom_lwbuf(w_block_addr, w_stride_len);

                int a_block_addr = (int)&A[m_blk][n_blk / DIN_PER_PACK];
                int a_stride_len = PACK_OF_COL_A;
                custom_matmul(a_block_addr, a_stride_len);
            }

            int y_block_addr = (int)&Y[m_blk][k_blk / DIN_PER_PACK];
            int y_stride_len = PACK_OF_COL_W;
            custom_sybuf(y_block_addr, y_stride_len);
        }
    }

#ifdef _DEBUG_INFO_
    // 打印时，只打印真实维度的结果，过滤掉 Padding 产生的垃圾 / 零值
    for (int m = 0; m < MATRIX_M; m++) {
        for (int k = 0; k < MATRIX_K; k++) {
            int packed_y = Y[m][k / DIN_PER_PACK];
            int shift = (3 - (k % DIN_PER_PACK)) * 8;
            int8_t val = (int8_t)((packed_y >> shift) & 0xFF);
            printf("%d\t", val);
        }
        printf("\n");
    }
#endif
}
