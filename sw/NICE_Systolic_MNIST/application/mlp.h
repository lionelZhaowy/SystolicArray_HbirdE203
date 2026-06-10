#include "insn.h"
#include <stdint.h>
#include <stdio.h>
//#define _DEBUG_INFO_

#define  MIN(a, b) 		 ((a) < (b) ? (a) : (b)) // Min Function

#define  ARRAY_SIZE      16 //16 32
#define  DIN_WIDTH       8
#define  DOUT_WIDTH      32
#define  DIN_PER_PACK    (DOUT_WIDTH / DIN_WIDTH)
#define  DIV_CEIL(x, y)  (((x) + (y) - 1) / (y)) // Ceil Function

#define  M_LINEAR1       32 //16
#define  N_LINEAR1       784
#define  K_LINEAR1       64
#define  M_LINEAR2       M_LINEAR1
#define  N_LINEAR2       K_LINEAR1
#define  K_LINEAR2       64
#define  M_LINEAR3       M_LINEAR2
#define  N_LINEAR3       K_LINEAR2
#define  K_LINEAR3       32
#define  M_LINEAR4       M_LINEAR3
#define  N_LINEAR4       K_LINEAR3
#define  K_LINEAR4       16
#define  M_LINEAR5       M_LINEAR4
#define  N_LINEAR5       K_LINEAR4
#define  K_LINEAR5       10

#define  PACK_PER_ARRAY      DIV_CEIL(ARRAY_SIZE, DIN_PER_PACK)
#define  PACK_OF_N_LINEAR1   DIV_CEIL(N_LINEAR1, DIN_PER_PACK)
#define  PACK_OF_K_LINEAR1   DIV_CEIL(K_LINEAR1, DIN_PER_PACK)
#define  PACK_OF_N_LINEAR2   DIV_CEIL(N_LINEAR2, DIN_PER_PACK)
#define  PACK_OF_K_LINEAR2   DIV_CEIL(K_LINEAR2, DIN_PER_PACK)
#define  PACK_OF_N_LINEAR3   DIV_CEIL(N_LINEAR3, DIN_PER_PACK)
#define  PACK_OF_K_LINEAR3   DIV_CEIL(K_LINEAR3, DIN_PER_PACK)
#define  PACK_OF_N_LINEAR4   DIV_CEIL(N_LINEAR4, DIN_PER_PACK)
#define  PACK_OF_K_LINEAR4   DIV_CEIL(K_LINEAR4, DIN_PER_PACK)
#define  PACK_OF_N_LINEAR5   DIV_CEIL(N_LINEAR5, DIN_PER_PACK)
#define  PACK_OF_K_LINEAR5   DIV_CEIL(K_LINEAR5, DIN_PER_PACK)


void linear1(
		int X[M_LINEAR1][PACK_OF_N_LINEAR1],
		int W[N_LINEAR1][PACK_OF_K_LINEAR1],
		int B[K_LINEAR1],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR1][PACK_OF_K_LINEAR1]
);
void linear2(
		int X[M_LINEAR2][PACK_OF_N_LINEAR2],
		int W[N_LINEAR2][PACK_OF_K_LINEAR2],
		int B[K_LINEAR2],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR2][PACK_OF_K_LINEAR2]
);
void linear3(
		int X[M_LINEAR3][PACK_OF_N_LINEAR3],
		int W[N_LINEAR3][PACK_OF_K_LINEAR3],
		int B[K_LINEAR3],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR3][PACK_OF_K_LINEAR3]
);
void linear4(
		int X[M_LINEAR4][PACK_OF_N_LINEAR4],
		int W[N_LINEAR4][PACK_OF_K_LINEAR4],
		int B[K_LINEAR4],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR4][PACK_OF_K_LINEAR4]
);
void linear5(
		int X[M_LINEAR5][PACK_OF_N_LINEAR5],
		int W[N_LINEAR5][PACK_OF_K_LINEAR5],
		int B[K_LINEAR5],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR5][PACK_OF_K_LINEAR5]
);


void linear1_normal(
		int X[M_LINEAR1][PACK_OF_N_LINEAR1],
		int W[N_LINEAR1][PACK_OF_K_LINEAR1],
		int B[K_LINEAR1],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR1][PACK_OF_K_LINEAR1]
);
void linear2_normal(
		int X[M_LINEAR2][PACK_OF_N_LINEAR2],
		int W[N_LINEAR2][PACK_OF_K_LINEAR2],
		int B[K_LINEAR2],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR2][PACK_OF_K_LINEAR2]
);
void linear3_normal(
		int X[M_LINEAR3][PACK_OF_N_LINEAR3],
		int W[N_LINEAR3][PACK_OF_K_LINEAR3],
		int B[K_LINEAR3],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR3][PACK_OF_K_LINEAR3]
);
void linear4_normal(
		int X[M_LINEAR4][PACK_OF_N_LINEAR4],
		int W[N_LINEAR4][PACK_OF_K_LINEAR4],
		int B[K_LINEAR4],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR4][PACK_OF_K_LINEAR4]
);
void linear5_normal(
		int X[M_LINEAR5][PACK_OF_N_LINEAR5],
		int W[N_LINEAR5][PACK_OF_K_LINEAR5],
		int B[K_LINEAR5],
		int M, int N, int ReLU_en,
		int Y[M_LINEAR5][PACK_OF_K_LINEAR5]
);
