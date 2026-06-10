#ifndef __INSN_H__
#define __INSN_H__
#include <stdint.h>
#include <hbird_sdk_soc.h>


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

#endif

