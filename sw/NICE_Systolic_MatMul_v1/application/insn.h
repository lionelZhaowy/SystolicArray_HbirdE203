#ifndef __INSN_H__
#define __INSN_H__
#include <stdint.h>
#include <hbird_sdk_soc.h>

#define  DIN_WIDTH     8
#define  DOUT_WIDTH    32
#define  ARRAY_SIZE    16
#define  COL_LEN    ARRAY_SIZE*DIN_WIDTH/DOUT_WIDTH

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


// normal test case without NICE accelerator.
void normal_case_orig(int8_t A[ARRAY_SIZE][ARRAY_SIZE], int8_t W[ARRAY_SIZE][ARRAY_SIZE], int32_t Y[ARRAY_SIZE][ARRAY_SIZE]);

void normal_case(int A[ARRAY_SIZE][COL_LEN], int W[ARRAY_SIZE][COL_LEN], int Y[ARRAY_SIZE][ARRAY_SIZE]);

// teat case using NICE accelerator.
void nice_case(int A[ARRAY_SIZE][COL_LEN], int W[ARRAY_SIZE][COL_LEN], int Y[ARRAY_SIZE][ARRAY_SIZE]);

#endif

