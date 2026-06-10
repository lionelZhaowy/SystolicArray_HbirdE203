#include "insn.h"
#include <stdio.h>
#define _DEBUG_INFO_

#include <stdint.h>
#include <stdio.h>


void normal_case(int A[MATRIX_M][PACK_OF_COL_A], int W[MATRIX_N][PACK_OF_COL_W], int Y[MATRIX_M][PACK_OF_COL_W]) {
    int N_shift = 22;
    int M_mult = 8419;
    int ReLU_en = 0;

    for (int i = 0; i < MATRIX_M; i++) {
        int32_t acc[MATRIX_K];
        for (int k = 0; k < MATRIX_K; k++) {
            acc[k] = 0;
        }

        for (int k = 0; k < MATRIX_N; k++) {
            int packed_a = A[i][k / DIN_PER_PACK];
            int shift_a = (3 - (k % DIN_PER_PACK)) * 8;
            int8_t a_val = (int8_t)((packed_a >> shift_a) & 0xFF);

            for (int j_pack = 0; j_pack < PACK_OF_COL_W; j_pack++) {
                int packed_w = W[k][j_pack];

                int8_t w0 = (int8_t)((packed_w >> 24) & 0xFF);
                int8_t w1 = (int8_t)((packed_w >> 16) & 0xFF);
                int8_t w2 = (int8_t)((packed_w >> 8)  & 0xFF);
                int8_t w3 = (int8_t)((packed_w >> 0)  & 0xFF);

                int j_base = j_pack * DIN_PER_PACK;
                if (j_base + 0 < MATRIX_K) acc[j_base + 0] += (int32_t)a_val * w0;
                if (j_base + 1 < MATRIX_K) acc[j_base + 1] += (int32_t)a_val * w1;
                if (j_base + 2 < MATRIX_K) acc[j_base + 2] += (int32_t)a_val * w2;
                if (j_base + 3 < MATRIX_K) acc[j_base + 3] += (int32_t)a_val * w3;
            }
        }

        for (int j_pack = 0; j_pack < PACK_OF_COL_W; j_pack++) {
            int32_t packed_y = 0;

            for (int byte_idx = 0; byte_idx < DIN_PER_PACK; byte_idx++) {
                int j = j_pack * DIN_PER_PACK + byte_idx;
                int32_t q_val = 0;

                if (j < MATRIX_K) {
                    int64_t temp = (int64_t)acc[j] * M_mult;
                    q_val = (int32_t)(temp >> N_shift);

                    if (ReLU_en && q_val < 0) {
                        q_val = 0;
                    }

                     if (q_val > 127) q_val = 127;
                     if (q_val < -128) q_val = -128;
                }

                uint8_t out_8 = (uint8_t)(q_val & 0xFF);

                int shift_y = (3 - byte_idx) * 8;
                packed_y |= ((uint32_t)out_8 << shift_y);
            }

            Y[i][j_pack] = packed_y;
        }
    }

#ifdef _DEBUG_INFO_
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
void nice_case(int A[MATRIX_M][PACK_OF_COL_A], int W[MATRIX_N][PACK_OF_COL_W], int Y[MATRIX_M][PACK_OF_COL_W]) {
    volatile int A_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int W_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int Y_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int B_buf[ARRAY_SIZE];

    volatile int N = 22;
    volatile int M = 2811;
    volatile int ReLU_en = 0;
    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);

    for (int i = 0; i < ARRAY_SIZE; i++) {
            B_buf[i] = 0;
        }


    for (int m_blk = 0; m_blk < MATRIX_M; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < MATRIX_K; k_blk += ARRAY_SIZE) {

            custom_lybuf((int)B_buf);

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
                            A_buf[i][j] = 0;
                        }
                    }
                }
                custom_matmul((int)A_buf);
            }

            custom_sybuf((int)Y_buf, (int)config);

            for (int i = 0; i < ARRAY_SIZE; i++) {
                for (int j = 0; j < PACK_PER_ARRAY; j++) {
                    int r = m_blk + i;
                    int c_pack = (k_blk / DIN_PER_PACK) + j;
                    if (r < MATRIX_M && c_pack < PACK_OF_COL_W) {
                        Y[r][c_pack] = Y_buf[i][j];
                    }
                }
            }
        }
    }

#ifdef _DEBUG_INFO_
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

