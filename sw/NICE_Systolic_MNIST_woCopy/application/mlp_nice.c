#include "mlp.h"


void linear1(
		int X[PAD_M_LINEAR1][PACK_OF_N_LINEAR1],
		int W[PAD_N_LINEAR1][PACK_OF_K_LINEAR1],
		int B[PAD_K_LINEAR1],
		int M, int N, int ReLU_en,
		int Y[PAD_M_LINEAR1][PACK_OF_K_LINEAR1]
) {

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);
    custom_sparam(config);

    for (int m_blk = 0; m_blk < PAD_M_LINEAR1; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < PAD_K_LINEAR1; k_blk += ARRAY_SIZE) {

        	int b_block_addr = (int)&B[k_blk];
            custom_lybuf(b_block_addr);

            for (int n_blk = 0; n_blk < PAD_N_LINEAR1; n_blk += ARRAY_SIZE) {
            	int w_block_addr = (int)&W[n_blk][k_blk / DIN_PER_PACK];
				int w_stride_len = PACK_OF_K_LINEAR1;
                custom_lwbuf(w_block_addr, w_stride_len);

                int x_block_addr = (int)&X[m_blk][n_blk / DIN_PER_PACK];
				int x_stride_len = PACK_OF_N_LINEAR1;
                custom_matmul(x_block_addr, x_stride_len);
            }

            int y_block_addr = (int)&Y[m_blk][k_blk / DIN_PER_PACK];
			int y_stride_len = PACK_OF_K_LINEAR1;
            custom_sybuf(y_block_addr, y_stride_len);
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
		int X[PAD_M_LINEAR2][PACK_OF_N_LINEAR2],
		int W[PAD_N_LINEAR2][PACK_OF_K_LINEAR2],
		int B[PAD_K_LINEAR2],
		int M, int N, int ReLU_en,
		int Y[PAD_M_LINEAR2][PACK_OF_K_LINEAR2]
) {

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);
    custom_sparam(config);

    for (int m_blk = 0; m_blk < PAD_M_LINEAR2; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < PAD_K_LINEAR2; k_blk += ARRAY_SIZE) {

        	int b_block_addr = (int)&B[k_blk];
            custom_lybuf(b_block_addr);

            for (int n_blk = 0; n_blk < PAD_N_LINEAR2; n_blk += ARRAY_SIZE) {
            	int w_block_addr = (int)&W[n_blk][k_blk / DIN_PER_PACK];
				int w_stride_len = PACK_OF_K_LINEAR2;
                custom_lwbuf(w_block_addr, w_stride_len);

                int x_block_addr = (int)&X[m_blk][n_blk / DIN_PER_PACK];
				int x_stride_len = PACK_OF_N_LINEAR2;
                custom_matmul(x_block_addr, x_stride_len);
            }

            int y_block_addr = (int)&Y[m_blk][k_blk / DIN_PER_PACK];
			int y_stride_len = PACK_OF_K_LINEAR2;
            custom_sybuf(y_block_addr, y_stride_len);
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
		int X[PAD_M_LINEAR3][PACK_OF_N_LINEAR3],
		int W[PAD_N_LINEAR3][PACK_OF_K_LINEAR3],
		int B[PAD_K_LINEAR3],
		int M, int N, int ReLU_en,
		int Y[PAD_M_LINEAR3][PACK_OF_K_LINEAR3]
) {

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);
    custom_sparam(config);

    for (int m_blk = 0; m_blk < PAD_M_LINEAR3; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < PAD_K_LINEAR3; k_blk += ARRAY_SIZE) {

        	int b_block_addr = (int)&B[k_blk];
            custom_lybuf(b_block_addr);

            for (int n_blk = 0; n_blk < PAD_N_LINEAR3; n_blk += ARRAY_SIZE) {
            	int w_block_addr = (int)&W[n_blk][k_blk / DIN_PER_PACK];
				int w_stride_len = PACK_OF_K_LINEAR3;
                custom_lwbuf(w_block_addr, w_stride_len);

                int x_block_addr = (int)&X[m_blk][n_blk / DIN_PER_PACK];
				int x_stride_len = PACK_OF_N_LINEAR3;
                custom_matmul(x_block_addr, x_stride_len);
            }

            int y_block_addr = (int)&Y[m_blk][k_blk / DIN_PER_PACK];
			int y_stride_len = PACK_OF_K_LINEAR3;
            custom_sybuf(y_block_addr, y_stride_len);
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
		int X[PAD_M_LINEAR4][PACK_OF_N_LINEAR4],
		int W[PAD_N_LINEAR4][PACK_OF_K_LINEAR4],
		int B[PAD_K_LINEAR4],
		int M, int N, int ReLU_en,
		int Y[PAD_M_LINEAR4][PACK_OF_K_LINEAR4]
) {

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);
    custom_sparam(config);

    for (int m_blk = 0; m_blk < PAD_M_LINEAR4; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < PAD_K_LINEAR4; k_blk += ARRAY_SIZE) {

        	int b_block_addr = (int)&B[k_blk];
            custom_lybuf(b_block_addr);

            for (int n_blk = 0; n_blk < PAD_N_LINEAR4; n_blk += ARRAY_SIZE) {
            	int w_block_addr = (int)&W[n_blk][k_blk / DIN_PER_PACK];
				int w_stride_len = PACK_OF_K_LINEAR4;
                custom_lwbuf(w_block_addr, w_stride_len);

                int x_block_addr = (int)&X[m_blk][n_blk / DIN_PER_PACK];
				int x_stride_len = PACK_OF_N_LINEAR4;
                custom_matmul(x_block_addr, x_stride_len);
            }

            int y_block_addr = (int)&Y[m_blk][k_blk / DIN_PER_PACK];
			int y_stride_len = PACK_OF_K_LINEAR4;
            custom_sybuf(y_block_addr, y_stride_len);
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
		int X[PAD_M_LINEAR5][PACK_OF_N_LINEAR5],
		int W[PAD_N_LINEAR5][PACK_OF_K_LINEAR5],
		int B[PAD_K_LINEAR5],
		int M, int N, int ReLU_en,
		int Y[PAD_M_LINEAR5][PACK_OF_K_LINEAR5]
) {

    volatile int config = ((ReLU_en & 0x1) << 31) | ((N & 0x1F) << 16) | (M & 0xFFFF);
    custom_sparam(config);

    for (int m_blk = 0; m_blk < PAD_M_LINEAR5; m_blk += ARRAY_SIZE) {
        for (int k_blk = 0; k_blk < PAD_K_LINEAR5; k_blk += ARRAY_SIZE) {

        	int b_block_addr = (int)&B[k_blk];
            custom_lybuf(b_block_addr);

            for (int n_blk = 0; n_blk < PAD_N_LINEAR5; n_blk += ARRAY_SIZE) {
            	int w_block_addr = (int)&W[n_blk][k_blk / DIN_PER_PACK];
				int w_stride_len = PACK_OF_K_LINEAR5;
                custom_lwbuf(w_block_addr, w_stride_len);

                int x_block_addr = (int)&X[m_blk][n_blk / DIN_PER_PACK];
				int x_stride_len = PACK_OF_N_LINEAR5;
                custom_matmul(x_block_addr, x_stride_len);
            }

            int y_block_addr = (int)&Y[m_blk][k_blk / DIN_PER_PACK];
			int y_stride_len = PACK_OF_K_LINEAR5;
            custom_sybuf(y_block_addr, y_stride_len);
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
