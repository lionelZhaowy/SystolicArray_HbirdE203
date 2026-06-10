#include "hbird_sdk_soc.h"
#include "gprof_api.h"
#include <stdio.h>

// TODO uncomment below if you are using RTOS
//#define USING_RTOS

#define SAMPLE_USING_SYSTIMER

extern void gprof_sample(unsigned long pc);

#ifndef USING_RTOS

// Sample in period interrupt, defined in PROF_HZ
#define SAMPLE_TIMER_TICKS     (SOC_TIMER_FREQ / PROF_HZ)

#ifdef SAMPLE_USING_SYSTIMER

/* * 方案：MTVEC 中断向量劫持
 * 加上 __attribute__((interrupt("machine"))) 告诉 GCC 这是一个纯正的中断处理函数，
 * 编译器会自动生成保存/恢复寄存器的代码和 mret 返回指令，完全不需要 SDK 的汇编支持。
 */
void gprof_trap_handler(void) __attribute__((interrupt("machine")));
void gprof_trap_handler(void)
{
    unsigned long mcause = __RV_CSR_READ(CSR_MCAUSE);

    // 检查是否是 Machine Timer Interrupt (0x80000007)
    if (mcause == 0x80000007UL) {

        // 1. 获取被中断时的 PC 指针
        unsigned long pc = (unsigned long) (__RV_CSR_READ(CSR_MEPC));

        // 2. 核心本地定时器 (CLINT) 重载
        uint64_t current_mtime = SysTimer_GetLoadValue();
        SysTimer_SetCompareValue(current_mtime + SAMPLE_TIMER_TICKS);

        // 3. 触发 gprof 采样
        gprof_sample(pc);

    } else {
        // 如果是其他异常或中断，保留原有的报错死循环逻辑
        printf("\r\n--- Trap / Exception ---\r\n");
        printf("MCAUSE: 0x%08lx\r\n", mcause);
        printf("MEPC  : 0x%08lx\r\n", (unsigned long)__RV_CSR_READ(CSR_MEPC));
        while(1);
    }
}
#endif

// setup timer
static void setup_gprof_timer(void)
{
#ifdef SAMPLE_USING_SYSTIMER
    // 初始化定时器下一次触发的比较值
    uint64_t current_mtime = SysTimer_GetLoadValue();
    SysTimer_SetCompareValue(current_mtime + SAMPLE_TIMER_TICKS);

    // 【核心修改】：劫持系统的异常入口寄存器 mtvec，强制指向我们写的 gprof_trap_handler
    // 注意：通过 & ~0x3UL 清除最低两位，确保使用的是 RISC-V 标准的 Direct (直接入口) 模式
    __RV_CSR_WRITE(CSR_MTVEC, (unsigned long)gprof_trap_handler & ~0x3UL);

    // 使能 Machine Timer Interrupt
    __RV_CSR_SET(CSR_MIE, 0x80);

    // 开启全局中断
    __enable_irq();
#else
    // TODO if you don't use rtos or SAMPLE_USING_SYSTIMER
#endif
}

static void stop_gprof_timer(void)
{
#ifdef SAMPLE_USING_SYSTIMER
    // 关闭 Machine Timer Interrupt
    __RV_CSR_CLEAR(CSR_MIE, 0x80);
#else
    // TODO if you don't use rtos or SAMPLE_USING_SYSTIMER
#endif
}
#endif

/* Stop profiling */
void gprof_off(void)
{
#ifndef USING_RTOS
    stop_gprof_timer();
#endif
}

/* Start profiling */
void gprof_on(void)
{
#ifndef USING_RTOS
    setup_gprof_timer();
#endif
}
