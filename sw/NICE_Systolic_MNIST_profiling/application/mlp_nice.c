#include "mlp.h"


void linear1(
		int X[M_LINEAR1][PACK_OF_N_LINEAR1],
		int W[N_LINEAR1][PACK_OF_K_LINEAR1],
		int B[K_LINEAR1],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR1][PACK_OF_K_LINEAR1]
) {
    volatile int X_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int W_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int Y_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int B_buf[ARRAY_SIZE];

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);

    for (int m_blk = 0; m_blk < M_LINEAR1; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < K_LINEAR1; k_blk += ARRAY_SIZE) {

        	for (int i = 0; i < ARRAY_SIZE; i++) {
				if (k_blk + i < K_LINEAR1) {
					B_buf[i] = B[k_blk + i];
				} else {
					B_buf[i] = 0;
				}
			}
            custom_lybuf((int)B_buf);

            for (int n_blk = 0; n_blk < N_LINEAR1; n_blk += ARRAY_SIZE) {
                // --- 处理 W 矩阵块并送入阵列 (读取 Pack 格式) ---
                for (int i = 0; i < ARRAY_SIZE; i++) {
                    for (int j = 0; j < PACK_PER_ARRAY; j++) {
                        int r = n_blk + i;
                        int c_pack = (k_blk / DIN_PER_PACK) + j;
                        if (r < N_LINEAR1 && c_pack < PACK_OF_K_LINEAR1) {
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
                        if (r < M_LINEAR1 && c_pack < PACK_OF_N_LINEAR1) {
                            X_buf[i][j] = X[r][c_pack];
                        } else {
                            X_buf[i][j] = 0;
                        }
                    }
                }
                custom_matmul((int)X_buf);
            }

            custom_sybuf((int)Y_buf, (int)config);

            for (int i = 0; i < ARRAY_SIZE; i++) {
                for (int j = 0; j < PACK_PER_ARRAY; j++) {
                    int r = m_blk + i;
                    int c_pack = (k_blk / DIN_PER_PACK) + j;
                    if (r < M_LINEAR1 && c_pack < PACK_OF_K_LINEAR1) {
                        Y[r][c_pack] = Y_buf[i][j];
                    }
                }
            }
        }
    }

#ifdef _DEBUG_INFO_
    for (int m = 0; m < M_LINEAR1; m++) {
        for (int k = 0; k < K_LINEAR1; k++) {
            int packed_y = Y[m][k / DIN_PER_PACK];
            int shift = (3 - (k % DIN_PER_PACK)) * 8;
            int8_t val = (int8_t)((packed_y >> shift) & 0xFF);
            printf("%d\t", val);
        }
        printf("\n");
    }
#endif
}


void linear2(
		int X[M_LINEAR2][PACK_OF_N_LINEAR2],
		int W[N_LINEAR2][PACK_OF_K_LINEAR2],
		int B[K_LINEAR2],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR2][PACK_OF_K_LINEAR2]
) {
    volatile int X_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int W_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int Y_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int B_buf[ARRAY_SIZE];

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);

    for (int m_blk = 0; m_blk < M_LINEAR2; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < K_LINEAR2; k_blk += ARRAY_SIZE) {

        	for (int i = 0; i < ARRAY_SIZE; i++) {
				if (k_blk + i < K_LINEAR2) {
					B_buf[i] = B[k_blk + i];
				} else {
					B_buf[i] = 0;
				}
			}
            custom_lybuf((int)B_buf);

            for (int n_blk = 0; n_blk < N_LINEAR2; n_blk += ARRAY_SIZE) {
                // --- 处理 W 矩阵块并送入阵列 (读取 Pack 格式) ---
                for (int i = 0; i < ARRAY_SIZE; i++) {
                    for (int j = 0; j < PACK_PER_ARRAY; j++) {
                        int r = n_blk + i;
                        int c_pack = (k_blk / DIN_PER_PACK) + j;
                        if (r < N_LINEAR2 && c_pack < PACK_OF_K_LINEAR2) {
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
                        if (r < M_LINEAR2 && c_pack < PACK_OF_N_LINEAR2) {
                            X_buf[i][j] = X[r][c_pack];
                        } else {
                            X_buf[i][j] = 0;
                        }
                    }
                }
                custom_matmul((int)X_buf);
            }

            custom_sybuf((int)Y_buf, (int)config);

            for (int i = 0; i < ARRAY_SIZE; i++) {
                for (int j = 0; j < PACK_PER_ARRAY; j++) {
                    int r = m_blk + i;
                    int c_pack = (k_blk / DIN_PER_PACK) + j;
                    if (r < M_LINEAR2 && c_pack < PACK_OF_K_LINEAR2) {
                        Y[r][c_pack] = Y_buf[i][j];
                    }
                }
            }
        }
    }

#ifdef _DEBUG_INFO_
    for (int m = 0; m < M_LINEAR2; m++) {
        for (int k = 0; k < K_LINEAR2; k++) {
            int packed_y = Y[m][k / DIN_PER_PACK];
            int shift = (3 - (k % DIN_PER_PACK)) * 8;
            int8_t val = (int8_t)((packed_y >> shift) & 0xFF);
            printf("%d\t", val);
        }
        printf("\n");
    }
#endif
}


void linear3(
		int X[M_LINEAR3][PACK_OF_N_LINEAR3],
		int W[N_LINEAR3][PACK_OF_K_LINEAR3],
		int B[K_LINEAR3],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR3][PACK_OF_K_LINEAR3]
) {
    volatile int X_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int W_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int Y_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int B_buf[ARRAY_SIZE];

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);

    for (int m_blk = 0; m_blk < M_LINEAR3; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < K_LINEAR3; k_blk += ARRAY_SIZE) {

        	for (int i = 0; i < ARRAY_SIZE; i++) {
				if (k_blk + i < K_LINEAR3) {
					B_buf[i] = B[k_blk + i];
				} else {
					B_buf[i] = 0;
				}
			}
            custom_lybuf((int)B_buf);

            for (int n_blk = 0; n_blk < N_LINEAR3; n_blk += ARRAY_SIZE) {
                // --- 处理 W 矩阵块并送入阵列 (读取 Pack 格式) ---
                for (int i = 0; i < ARRAY_SIZE; i++) {
                    for (int j = 0; j < PACK_PER_ARRAY; j++) {
                        int r = n_blk + i;
                        int c_pack = (k_blk / DIN_PER_PACK) + j;
                        if (r < N_LINEAR3 && c_pack < PACK_OF_K_LINEAR3) {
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
                        if (r < M_LINEAR3 && c_pack < PACK_OF_N_LINEAR3) {
                            X_buf[i][j] = X[r][c_pack];
                        } else {
                            X_buf[i][j] = 0;
                        }
                    }
                }
                custom_matmul((int)X_buf);
            }

            custom_sybuf((int)Y_buf, (int)config);

            for (int i = 0; i < ARRAY_SIZE; i++) {
                for (int j = 0; j < PACK_PER_ARRAY; j++) {
                    int r = m_blk + i;
                    int c_pack = (k_blk / DIN_PER_PACK) + j;
                    if (r < M_LINEAR3 && c_pack < PACK_OF_K_LINEAR3) {
                        Y[r][c_pack] = Y_buf[i][j];
                    }
                }
            }
        }
    }

#ifdef _DEBUG_INFO_
    for (int m = 0; m < M_LINEAR3; m++) {
        for (int k = 0; k < K_LINEAR3; k++) {
            int packed_y = Y[m][k / DIN_PER_PACK];
            int shift = (3 - (k % DIN_PER_PACK)) * 8;
            int8_t val = (int8_t)((packed_y >> shift) & 0xFF);
            printf("%d\t", val);
        }
        printf("\n");
    }
#endif
}


void linear4(
		int X[M_LINEAR4][PACK_OF_N_LINEAR4],
		int W[N_LINEAR4][PACK_OF_K_LINEAR4],
		int B[K_LINEAR4],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR4][PACK_OF_K_LINEAR4]
) {
    volatile int X_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int W_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int Y_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int B_buf[ARRAY_SIZE];

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);

    for (int m_blk = 0; m_blk < M_LINEAR4; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < K_LINEAR4; k_blk += ARRAY_SIZE) {

        	for (int i = 0; i < ARRAY_SIZE; i++) {
				if (k_blk + i < K_LINEAR4) {
					B_buf[i] = B[k_blk + i];
				} else {
					B_buf[i] = 0;
				}
			}
            custom_lybuf((int)B_buf);

            for (int n_blk = 0; n_blk < N_LINEAR4; n_blk += ARRAY_SIZE) {
                // --- 处理 W 矩阵块并送入阵列 (读取 Pack 格式) ---
                for (int i = 0; i < ARRAY_SIZE; i++) {
                    for (int j = 0; j < PACK_PER_ARRAY; j++) {
                        int r = n_blk + i;
                        int c_pack = (k_blk / DIN_PER_PACK) + j;
                        if (r < N_LINEAR4 && c_pack < PACK_OF_K_LINEAR4) {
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
                        if (r < M_LINEAR4 && c_pack < PACK_OF_N_LINEAR4) {
                            X_buf[i][j] = X[r][c_pack];
                        } else {
                            X_buf[i][j] = 0;
                        }
                    }
                }
                custom_matmul((int)X_buf);
            }

            custom_sybuf((int)Y_buf, (int)config);

            for (int i = 0; i < ARRAY_SIZE; i++) {
                for (int j = 0; j < PACK_PER_ARRAY; j++) {
                    int r = m_blk + i;
                    int c_pack = (k_blk / DIN_PER_PACK) + j;
                    if (r < M_LINEAR4 && c_pack < PACK_OF_K_LINEAR4) {
                        Y[r][c_pack] = Y_buf[i][j];
                    }
                }
            }
        }
    }

#ifdef _DEBUG_INFO_
    for (int m = 0; m < M_LINEAR4; m++) {
        for (int k = 0; k < K_LINEAR4; k++) {
            int packed_y = Y[m][k / DIN_PER_PACK];
            int shift = (3 - (k % DIN_PER_PACK)) * 8;
            int8_t val = (int8_t)((packed_y >> shift) & 0xFF);
            printf("%d\t", val);
        }
        printf("\n");
    }
#endif
}


void linear5(
		int X[M_LINEAR5][PACK_OF_N_LINEAR5],
		int W[N_LINEAR5][PACK_OF_K_LINEAR5],
		int B[K_LINEAR5],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR5][PACK_OF_K_LINEAR5]
) {
    volatile int X_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int W_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int Y_buf[ARRAY_SIZE][PACK_PER_ARRAY];
    volatile int B_buf[ARRAY_SIZE];

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);

    for (int m_blk = 0; m_blk < M_LINEAR5; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < K_LINEAR5; k_blk += ARRAY_SIZE) {

        	for (int i = 0; i < ARRAY_SIZE; i++) {
				if (k_blk + i < K_LINEAR5) {
					B_buf[i] = B[k_blk + i];
				} else {
					B_buf[i] = 0;
				}
			}
            custom_lybuf((int)B_buf);

            for (int n_blk = 0; n_blk < N_LINEAR5; n_blk += ARRAY_SIZE) {
                // --- 处理 W 矩阵块并送入阵列 (读取 Pack 格式) ---
                for (int i = 0; i < ARRAY_SIZE; i++) {
                    for (int j = 0; j < PACK_PER_ARRAY; j++) {
                        int r = n_blk + i;
                        int c_pack = (k_blk / DIN_PER_PACK) + j;
                        if (r < N_LINEAR5 && c_pack < PACK_OF_K_LINEAR5) {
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
                        if (r < M_LINEAR5 && c_pack < PACK_OF_N_LINEAR5) {
                            X_buf[i][j] = X[r][c_pack];
                        } else {
                            X_buf[i][j] = 0;
                        }
                    }
                }
                custom_matmul((int)X_buf);
            }

            custom_sybuf((int)Y_buf, (int)config);

            for (int i = 0; i < ARRAY_SIZE; i++) {
                for (int j = 0; j < PACK_PER_ARRAY; j++) {
                    int r = m_blk + i;
                    int c_pack = (k_blk / DIN_PER_PACK) + j;
                    if (r < M_LINEAR5 && c_pack < PACK_OF_K_LINEAR5) {
                        Y[r][c_pack] = Y_buf[i][j];
                    }
                }
            }
        }
    }

#ifdef _DEBUG_INFO_
    for (int m = 0; m < M_LINEAR5; m++) {
        for (int k = 0; k < K_LINEAR5; k++) {
            int packed_y = Y[m][k / DIN_PER_PACK];
            int shift = (3 - (k % DIN_PER_PACK)) * 8;
            int8_t val = (int8_t)((packed_y >> shift) & 0xFF);
            printf("%d\t", val);
        }
        printf("\n");
    }
#endif
}
