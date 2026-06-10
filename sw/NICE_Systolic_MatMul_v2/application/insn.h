#ifndef __INSN_H__
#define __INSN_H__
#include <stdint.h>
#include <hbird_sdk_soc.h>

#define  DIN_WIDTH       8
#define  DOUT_WIDTH      32

//#define  ARRAY_SIZE      16
//#define  MATRIX_M        9
//#define  MATRIX_N        17
//#define  MATRIX_K        50
//--------------------------------------------------------------------
//#define  ARRAY_SIZE      16
//#define  MATRIX_M        32
//#define  MATRIX_N        16
//#define  MATRIX_K        16
//--------------------------------------------------------------------
#define  ARRAY_SIZE      16
#define  MATRIX_M        32
#define  MATRIX_N        48
#define  MATRIX_K        64

#define  DIN_PER_PACK    (DOUT_WIDTH / DIN_WIDTH)
#define  DIV_CEIL(x, y)  (((x) + (y) - 1) / (y)) // Ceil Function
#define  PACK_OF_COL_A   DIV_CEIL(MATRIX_N, DIN_PER_PACK)
#define  PACK_OF_COL_W   DIV_CEIL(MATRIX_K, DIN_PER_PACK)
#define  PACK_PER_ARRAY  DIV_CEIL(ARRAY_SIZE, DIN_PER_PACK)
#define  MIN(a, b) 		 ((a) < (b) ? (a) : (b)) // Min Function
////////////////////////////////////////////////////////////

// custom lwbuf
__STATIC_FORCEINLINE void custom_lwbuf(int addr)
{
    int zero = 0;
    
    asm volatile (
       ".insn r 0x7b, 2, 1, x0, %1, x0"
           :"=r"(zero)
           :"r"(addr)
     );
}

// custom sybuf
__STATIC_FORCEINLINE void custom_sybuf(int addr)
{
	int zero = 0;

	asm volatile (
	   ".insn r 0x7b, 2, 2, x0, %1, x0"
		   :"=r"(zero)
		   :"r"(addr)
	);
}

// custom matmul
__STATIC_FORCEINLINE void custom_matmul(int addr)
{
    int zero = 0;

    asm volatile (
       ".insn r 0x7b, 2, 4, x0, %1, x0"
             :"=r"(zero)
             :"r"(addr)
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


// normal test case without NICE accelerator.
void normal_case_orig(int8_t A[MATRIX_M][MATRIX_N], int8_t W[MATRIX_N][MATRIX_K], int32_t Y[MATRIX_M][MATRIX_K]);

void normal_case_orig_tiled(int8_t A[MATRIX_M][MATRIX_N], int8_t W[MATRIX_N][MATRIX_K], int32_t Y[MATRIX_M][MATRIX_K]);

void normal_case(int A[MATRIX_M][PACK_OF_COL_A], int W[MATRIX_N][PACK_OF_COL_W], int Y[MATRIX_M][MATRIX_K]);

// teat case using NICE accelerator.
void nice_case(int A[MATRIX_M][PACK_OF_COL_A], int W[MATRIX_N][PACK_OF_COL_W], int Y[MATRIX_M][MATRIX_K]);

#endif

