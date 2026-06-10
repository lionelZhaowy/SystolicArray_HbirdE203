#ifndef __INSN_H__
#define __INSN_H__
#include <stdint.h>
#include <hbird_sdk_soc.h>

#define  DIN_WIDTH       8
#define  DOUT_WIDTH      32
#define  ARRAY_SIZE      16

#define  MATRIX_M        24
#define  MATRIX_N        49
#define  MATRIX_K        69

#define  DIN_PER_PACK    (DOUT_WIDTH / DIN_WIDTH)
#define  DIV_CEIL(x, y)  (((x) + (y) - 1) / (y)) // Ceil Function
#define  PAD_M           (DIV_CEIL(MATRIX_M, ARRAY_SIZE) * ARRAY_SIZE)
#define  PAD_N           (DIV_CEIL(MATRIX_N, ARRAY_SIZE) * ARRAY_SIZE)
#define  PAD_K           (DIV_CEIL(MATRIX_K, ARRAY_SIZE) * ARRAY_SIZE)
#define  PACK_OF_COL_A   (PAD_N / DIN_PER_PACK)
#define  PACK_OF_COL_W   (PAD_K / DIN_PER_PACK)
#define  RAW_PACK_OF_COL_A  DIV_CEIL(MATRIX_N, DIN_PER_PACK)
#define  RAW_PACK_OF_COL_W  DIV_CEIL(MATRIX_K, DIN_PER_PACK)
////////////////////////////////////////////////////////////

// custom lwbuf
__STATIC_FORCEINLINE void custom_lwbuf(int addr, int len)
{
    int zero = 0;
    
    asm volatile (
       ".insn r 0x7b, 3, 1, x0, %1, %2"
           :"=r"(zero)
           :"r"(addr), "r" (len)
     );
}

// custom sybuf
__STATIC_FORCEINLINE void custom_sybuf(int addr, int len)
{
	int zero = 0;

	asm volatile (
	   ".insn r 0x7b, 3, 2, x0, %1, %2"
		   :"=r"(zero)
		   :"r" (addr), "r" (len)
	);
}

// custom matmul
__STATIC_FORCEINLINE void custom_matmul(int addr, int len)
{
    int zero = 0;

    asm volatile (
       ".insn r 0x7b, 3, 4, x0, %1, %2"
             :"=r"(zero)
             :"r"(addr), "r" (len)
     );
}

// custom lybuf
__STATIC_FORCEINLINE void custom_lybuf(int addr)
{
    int zero = 0;

    asm volatile (
       ".insn r 0x7b, 2, 3, x0, %1, x0"
           :"=r"(zero)
           :"r"(addr)
     );
}

// custom sparam
__STATIC_FORCEINLINE void custom_sparam(int config)
{
	int zero = 0;

	asm volatile (
	   ".insn r 0x7b, 2, 5, x0, %1, x0"
		   :"=r"(zero)
		   :"r" (config)
	);
}

// normal test case without NICE accelerator.
void normal_case(int A[MATRIX_M][PACK_OF_COL_A], int W[MATRIX_N][PACK_OF_COL_W], int B[MATRIX_K], int Y[MATRIX_M][PACK_OF_COL_W], int M_mult, int N_shift, int ReLU_en);

// teat case using NICE accelerator.
void nice_case(int A[MATRIX_M][PACK_OF_COL_A], int W[MATRIX_N][PACK_OF_COL_W], int B[MATRIX_K], int Y[MATRIX_M][PACK_OF_COL_W], int M_mult, int N_shift, int ReLU_en);

#endif

